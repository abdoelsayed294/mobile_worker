import '../../domain/entities/worker_config.dart';
import '../../domain/repo/mobile_worker_repository.dart';
import '../data_source/worker_remote_data_source.dart';

class MobileWorkerRepositoryImpl implements MobileWorkerRepository {
  MobileWorkerRepositoryImpl(this._remote);
  final WorkerRemoteDataSource _remote;

  @override
  Stream<String> get messages => _remote.messages;
  @override
  bool get isConnected => _remote.isConnected;
  @override
  Future<void> connect(WorkerConfig config, int cores) => _remote.connect(config, cores);
  @override
  void send(String message) => _remote.send(message);
  @override
  Future<void> disconnect() => _remote.disconnect();
}
