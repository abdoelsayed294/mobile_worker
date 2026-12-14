import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/entities/worker_config.dart';
import '../domain/entities/worker_metrics.dart';
import '../domain/entities/worker_task.dart';
import '../domain/repo/mobile_worker_repository.dart';
import '../../../core/services/hash_search_engine.dart';
import '../domain/usecases/connect_worker_use_case.dart';
import '../domain/usecases/disconnect_worker_use_case.dart';
import 'mobile_worker_state.dart';

class MobileWorkerCubit extends Cubit<MobileWorkerState> {
  MobileWorkerCubit({
    required ConnectWorkerUseCase connectWorker,
    required DisconnectWorkerUseCase disconnectWorker,
    required MobileWorkerRepository repository,
    required HashSearchEngine searchEngine,
  }) : _connectWorker = connectWorker,
       _disconnectWorker = disconnectWorker,
       _repository = repository,
       _searchEngine = searchEngine,
       super(const MobileWorkerState());

  final ConnectWorkerUseCase _connectWorker;
  final DisconnectWorkerUseCase _disconnectWorker;
  final MobileWorkerRepository _repository;
  final HashSearchEngine _searchEngine;
  StreamSubscription<String>? _messagesSubscription;
  Timer? _heartbeatTimer;
  Timer? _readyRetryTimer;
  WorkerConfig? _config;
  int _cores = 1;
  int _lastProgress = 0;
  DateTime? _chunkStartedAt;
  int _activeChunkId = -1;
  bool _abortRequested = false;
  bool _handlingTask = false;
  bool _abortAckSent = false;

  Future<void> connect(WorkerConfig config) async {
    if (state.status == MobileWorkerStatus.connecting) return;
    emit(state.copyWith(status: MobileWorkerStatus.connecting, message: 'Connecting to Coordinator...', clearPassword: true));
    _config = config;
    _abortAckSent = false;
    _cores = Platform.numberOfProcessors.clamp(1, 16).toInt();
    try {
      await _messagesSubscription?.cancel();
      // Subscribe before HELLO so an immediate server response is not missed.
      _messagesSubscription = _repository.messages.listen(_handleMessage, onError: (Object e) => _fail(e.toString()));
      await _connectWorker(config, _cores);
      if (!_repository.isConnected) throw StateError('Socket connection was not established');
      _startHeartbeat();
      _repository.send('READY');
      emit(state.copyWith(status: MobileWorkerStatus.connected, message: 'Registered with Coordinator', workerId: config.workerId));
    } catch (e) {
      await _cleanupSocket();
      _fail(e.toString());
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_repository.isConnected) return;
      _sendHeartbeat(_currentHashesPerSecond());
    });
  }

  /// Average speed of the chunk being processed (candidates checked / seconds
  /// since the chunk started). 0 while idle.
  int _currentHashesPerSecond() {
    final startedAt = _chunkStartedAt;
    if (startedAt == null) return 0;
    final seconds = DateTime.now().difference(startedAt).inMicroseconds / 1000000;
    return seconds <= 0 ? 0 : (_lastProgress / seconds).round();
  }

  void _sendHeartbeat(int hashesPerSecond) {
    try {
      _repository.send('HEARTBEAT $_cores $hashesPerSecond $_activeChunkId $_lastProgress');
    } catch (_) {}
  }

  void _handleMessage(String message) {
    if (isClosed) return;
    if (message == 'CONNECTION_CLOSED') {
      _searchEngine.cancel();
      _stopTimers();
      emit(state.copyWith(status: MobileWorkerStatus.disconnected, message: 'Coordinator connection closed'));
      return;
    }
    if (message.startsWith('SOCKET_ERROR') || message.startsWith('ERROR')) {
      _fail(message);
      return;
    }
    if (message == 'ABORT') {
      final sinceAbort = Stopwatch()..start();
      _abortRequested = true;
      _handlingTask = false;
      _stopAndAcknowledgeAbort(sinceAbort);
      emit(state.copyWith(status: MobileWorkerStatus.connected, message: 'Search cancelled by Coordinator'));
      return;
    }
    if (message == 'NOTFOUND') {
      _abortRequested = true;
      _searchEngine.cancel();
      _handlingTask = false;
      emit(state.copyWith(status: MobileWorkerStatus.completed, message: 'Keyspace exhausted - NOT FOUND'));
      return;
    }
    if (message == 'DONE') {
      _readyRetryTimer?.cancel();
      _readyRetryTimer = Timer(const Duration(seconds: 2), () {
        if (_repository.isConnected && !_handlingTask) _repository.send('READY');
      });
      return;
    }
    if (message.startsWith('TASK ')) {
      _readyRetryTimer?.cancel();
      _runTask(message);
    }
  }

  /// Stops all local isolates, then reports how long the stop took so the
  /// coordinator can verify the global-cancellation latency of this device.
  Future<void> _stopAndAcknowledgeAbort(Stopwatch sinceAbort) async {
    await _searchEngine.cancel();
    sinceAbort.stop();
    _sendAbortAck(sinceAbort.elapsedMilliseconds);
  }

  void _sendAbortAck(int elapsedMs) {
    final config = _config;
    if (_abortAckSent || config == null || !_repository.isConnected) return;
    _abortAckSent = true;
    try {
      _repository.send('ABORT_ACK ${config.workerId} $elapsedMs');
    } catch (_) {}
  }

  Future<void> _runTask(String message) async {
    if (_handlingTask || _config == null) return;
    _handlingTask = true;
    _abortRequested = false;
    try {
      final task = WorkerTask.fromMessage(message);
      _lastProgress = 0;
      _activeChunkId = task.id;
      _chunkStartedAt = DateTime.now();
      final total = task.to - task.from;
      emit(state.copyWith(
        status: MobileWorkerStatus.working,
        message: 'Processing chunk ${task.id} (generation ${task.generation})',
        metrics: WorkerMetrics(checked: 0, total: total, activeChunkId: task.id),
      ));

      final found = await _searchEngine.search(
        from: task.from,
        to: task.to,
        passwordLength: _config!.passwordLength,
        charset: _config!.charset,
        targetHash: _config!.targetHash,
        cores: _cores,
        onProgress: (checked) {
          _lastProgress = checked;
          emit(state.copyWith(metrics: WorkerMetrics(
            checked: checked,
            total: total,
            activeChunkId: task.id,
            hashesPerSecond: _currentHashesPerSecond(),
          )));
        },
      );

      if (!_repository.isConnected || _abortRequested) return;
      // Report the chunk's measured speed before the result, like the Java
      // worker does, so the coordinator can size the next chunk for this device.
      _sendHeartbeat(_currentHashesPerSecond());
      if (found != null) {
        _repository.send('RESULT ${task.id} ${task.generation} FOUND $found');
        _sendAbortAck(0);
        emit(state.copyWith(status: MobileWorkerStatus.completed, message: 'Password found: $found', passwordFound: found));
      } else {
        _repository.send('RESULT ${task.id} ${task.generation} NOTFOUND');
        emit(state.copyWith(status: MobileWorkerStatus.connected, message: 'Chunk ${task.id} completed'));
      }
    } catch (e) {
      _fail('Task failed: $e');
    } finally {
      _handlingTask = false;
      _lastProgress = 0;
      _activeChunkId = -1;
      _chunkStartedAt = null;
      if (_repository.isConnected && !_abortRequested && state.status != MobileWorkerStatus.completed) {
        try { _repository.send('READY'); } catch (_) {}
      }
    }
  }

  Future<void> disconnect() async {
    _abortRequested = true;
    await _searchEngine.cancel();
    _stopTimers();
    await _cleanupSocket();
    emit(state.copyWith(status: MobileWorkerStatus.disconnected, message: 'Disconnected', metrics: const WorkerMetrics(), clearPassword: true));
  }

  Future<void> _cleanupSocket() async {
    await _messagesSubscription?.cancel();
    _messagesSubscription = null;
    await _disconnectWorker();
  }

  void _fail(String message) {
    _stopTimers();
    emit(state.copyWith(status: MobileWorkerStatus.error, message: message));
  }

  void _stopTimers() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _readyRetryTimer?.cancel();
    _readyRetryTimer = null;
  }

  @override
  Future<void> close() async {
    await _searchEngine.cancel();
    _stopTimers();
    await _messagesSubscription?.cancel();
    await _disconnectWorker();
    return super.close();
  }
}