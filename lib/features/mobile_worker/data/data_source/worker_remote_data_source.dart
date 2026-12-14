import 'dart:convert';
import 'dart:io';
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
  
    final environment = await _describeDevice();
    await _client.connect(config.host, config.port);
    final encodedCharset = base64.encode(utf8.encode(config.charset));
    final encodedEnvironment = base64.encode(utf8.encode(environment));
    _client.send(
      'HELLO ${config.workerId} $cores ${config.passwordLength} '
      '${config.targetHash.toLowerCase()} $encodedCharset $encodedEnvironment',
    );
  }

  Future<String> _describeDevice() async {
    var model = Platform.localHostname;
    if (Platform.isAndroid) {
      try {
        final maker = await Process.run('getprop', ['ro.product.manufacturer']);
        final name = await Process.run('getprop', ['ro.product.model']);
        final value = '${maker.stdout.toString().trim()} ${name.stdout.toString().trim()}'.trim();
        if (value.isNotEmpty) model = value;
      } catch (_) {
        
      }
    }
    return 'device=$model|${Platform.operatingSystem}|${Platform.operatingSystemVersion}'
        '|processors=${Platform.numberOfProcessors}';
  }

  @override
  void send(String message) => _client.send(message);

  @override
  Future<void> disconnect() => _client.disconnect();
}