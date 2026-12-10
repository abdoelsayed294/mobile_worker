import '../domain/entities/worker_metrics.dart';

enum MobileWorkerStatus { disconnected, connecting, connected, working, completed, error }

class MobileWorkerState {
  const MobileWorkerState({
    this.status = MobileWorkerStatus.disconnected,
    this.message = 'Ready to connect',
    this.workerId = '',
    this.metrics = const WorkerMetrics(),
    this.passwordFound,
  });

  final MobileWorkerStatus status;
  final String message;
  final String workerId;
  final WorkerMetrics metrics;
  final String? passwordFound;

  MobileWorkerState copyWith({
    MobileWorkerStatus? status,
    String? message,
    String? workerId,
    WorkerMetrics? metrics,
    String? passwordFound,
    bool clearPassword = false,
  }) => MobileWorkerState(
    status: status ?? this.status,
    message: message ?? this.message,
    workerId: workerId ?? this.workerId,
    metrics: metrics ?? this.metrics,
    passwordFound: clearPassword ? null : (passwordFound ?? this.passwordFound),
  );
}
