import 'dart:convert';
import '../../../../core/networking/tcp_client.dart';
import '../../domain/entities/worker_config.dart';

abstract interface class WorkerRemoteDataSource {
  Stream<String> get messages;
  bool get isConnected;
  Future<void> connect(WorkerConfig config, int cores);
  void send(String message);
  Future<void> disconnect();
}

class WorkerRemoteDataSourceImpl implements WorkerRemoteDataSource {
  WorkerRemoteDataSourceImpl(this._client);
  final TcpClient _client;

  @override
  Stream<String> get messages => _client.messages;
  @override
  bool get isConnected => _client.isConnected;

  @override
  Future<void> connect(WorkerConfig config, int cores) async {
    await _client.connect(config.host, config.port);
    final encodedCharset = base64.encode(utf8.encode(config.charset));
    _client.send(
      'HELLO ${config.workerId} $cores ${config.passwordLength} '
      '${config.targetHash.toLowerCase()} $encodedCharset',
    );
  }

  @override
  void send(String message) => _client.send(message);

  @override
  Future<void> disconnect() => _client.disconnect();
}
