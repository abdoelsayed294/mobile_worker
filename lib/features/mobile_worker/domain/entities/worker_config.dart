class WorkerConfig {
  const WorkerConfig({
    required this.host,
    required this.port,
    required this.workerId,
    required this.charset,
    required this.passwordLength,
    required this.targetHash,
  });

  final String host;
  final int port;
  final String workerId;
  final String charset;
  final int passwordLength;
  final String targetHash;

  int get coreCount => 1; // Replaced at runtime by the device's reported processor count.
}
