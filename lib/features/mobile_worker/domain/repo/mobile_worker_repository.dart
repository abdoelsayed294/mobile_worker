import '../entities/worker_config.dart';

abstract interface class MobileWorkerRepository {
  Stream<String> get messages;
  bool get isConnected;
  Future<void> connect(WorkerConfig config, int cores);
  void send(String message);
  Future<void> disconnect();
}
