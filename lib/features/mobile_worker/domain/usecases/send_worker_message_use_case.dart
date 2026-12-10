import '../repo/mobile_worker_repository.dart';

class SendWorkerMessageUseCase {
  SendWorkerMessageUseCase(this._repository);
  final MobileWorkerRepository _repository;
  void call(String message) => _repository.send(message);
}
