import '../entities/worker_config.dart';
import '../repo/mobile_worker_repository.dart';

class ConnectWorkerUseCase {
  ConnectWorkerUseCase(this._repository);
  final MobileWorkerRepository _repository;
  Future<void> call(WorkerConfig config, int cores) => _repository.connect(config, cores);
}
