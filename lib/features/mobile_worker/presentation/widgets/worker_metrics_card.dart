import 'package:flutter/material.dart';
import '../../../../core/theming/app_colors.dart';
import '../../domain/entities/worker_metrics.dart';

class WorkerMetricsCard extends StatelessWidget {
  const WorkerMetricsCard({super.key, required this.metrics, required this.cores, required this.workerId});
  final WorkerMetrics metrics;
  final int cores;
  final String workerId;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.navy, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('DEVICE PERFORMANCE', style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _metric('Worker ID', workerId.isEmpty ? '—' : workerId)),
          Expanded(child: _metric('CPU cores', '$cores')),
          Expanded(child: _metric('Active chunk', metrics.activeChunkId < 0 ? '—' : '${metrics.activeChunkId}')),
        ]),
        const SizedBox(height: 18),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Chunk progress', style: TextStyle(color: Colors.white70, fontSize: 12)),
          Text('${(metrics.progress * 100).toStringAsFixed(1)}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: metrics.progress, minHeight: 8, backgroundColor: Colors.white24, color: AppColors.primary)),
        const SizedBox(height: 8),
        Text('${metrics.checked} / ${metrics.total} hashes checked', style: const TextStyle(color: Colors.white60, fontSize: 11)),
      ]),
    );
  }

  Widget _metric(String label, String value) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
    const SizedBox(height: 5),
    Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
  ]);
}
