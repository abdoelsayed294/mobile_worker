class WorkerTask {
  const WorkerTask({
    required this.id,
    required this.generation,
    required this.from,
    required this.to,
  });

  final int id;
  final int generation;
  final int from;
  final int to;

  factory WorkerTask.fromMessage(String message) {
    final parts = message.trim().split(RegExp(r'\s+'));
    if (parts.length != 5 || parts[0] != 'TASK') {
      throw FormatException('Invalid TASK message: $message');
    }
    return WorkerTask(
      id: int.parse(parts[1]),
      generation: int.parse(parts[2]),
      from: int.parse(parts[3]),
      to: int.parse(parts[4]),
    );
  }
}
