import 'package:flutter/material.dart';
import '../../../../core/theming/app_colors.dart';
import '../../logic/mobile_worker_state.dart';

class WorkerStatusCard extends StatelessWidget {
  const WorkerStatusCard({super.key, required this.state});
  final MobileWorkerState state;

  @override
  Widget build(BuildContext context) {
    final color = switch (state.status) {
      MobileWorkerStatus.connected => AppColors.success,
      MobileWorkerStatus.working => AppColors.primary,
      MobileWorkerStatus.connecting => AppColors.warning,
      MobileWorkerStatus.error => AppColors.danger,
      MobileWorkerStatus.completed => AppColors.success,
      MobileWorkerStatus.disconnected => AppColors.muted,
    };
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Row(children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(state.status.name.toUpperCase(), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1)),
          const SizedBox(height: 4),
          Text(state.message, style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w500)),
        ])),
      ]),
    );
  }
}
