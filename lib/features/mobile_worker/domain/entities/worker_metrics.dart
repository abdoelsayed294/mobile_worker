class WorkerMetrics {
  const WorkerMetrics({
    this.hashesPerSecond = 0,
    this.checked = 0,
    this.total = 0,
    this.activeChunkId = -1,
  });

  final int hashesPerSecond;
  final int checked;
  final int total;
  final int activeChunkId;

  double get progress => total <= 0 ? 0 : (checked / total).clamp(0.0, 1.0);
}
