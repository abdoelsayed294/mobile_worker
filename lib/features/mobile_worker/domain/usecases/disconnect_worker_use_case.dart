import '../repo/mobile_worker_repository.dart';

class DisconnectWorkerUseCase {
  DisconnectWorkerUseCase(this._repository);
  final MobileWorkerRepository _repository;
  Future<void> call() => _repository.disconnect();
}
