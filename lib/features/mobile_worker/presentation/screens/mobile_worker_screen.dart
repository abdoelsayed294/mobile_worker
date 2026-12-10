import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theming/app_colors.dart';
import '../../logic/mobile_worker_cubit.dart';
import '../../logic/mobile_worker_state.dart';
import '../widgets/connection_form.dart';
import '../widgets/worker_metrics_card.dart';
import '../widgets/worker_status_card.dart';

class MobileWorkerScreen extends StatelessWidget {
  const MobileWorkerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.navy,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Row(children: [
          Icon(Icons.hub_rounded, color: AppColors.primary),
          SizedBox(width: 10),
          Text('Mobile Worker', style: TextStyle(fontWeight: FontWeight.bold)),
        ]),
        actions: [
          BlocBuilder<MobileWorkerCubit, MobileWorkerState>(
            builder: (context, state) => IconButton(
              tooltip: 'Disconnect',
              onPressed: state.status == MobileWorkerStatus.disconnected || state.status == MobileWorkerStatus.connecting
                  ? null
                  : () => context.read<MobileWorkerCubit>().disconnect(),
              icon: const Icon(Icons.power_settings_new),
            ),
          ),
        ],
      ),
      body: BlocConsumer<MobileWorkerCubit, MobileWorkerState>(
        listener: (context, state) {
          if (state.status == MobileWorkerStatus.error) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message), backgroundColor: AppColors.danger));
          }
        },
        builder: (context, state) {
          final connected = state.status == MobileWorkerStatus.connected ||
              state.status == MobileWorkerStatus.working ||
              state.status == MobileWorkerStatus.completed;
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text('Distributed SHA-256', style: TextStyle(color: AppColors.navy, fontSize: 25, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('Connect this phone to your Java Coordinator and contribute its CPU cores to the search.', style: TextStyle(color: AppColors.muted, height: 1.45)),
                const SizedBox(height: 20),
                WorkerStatusCard(state: state),
                const SizedBox(height: 14),
                WorkerMetricsCard(metrics: state.metrics, cores: Platform.numberOfProcessors, workerId: state.workerId),
                if (state.passwordFound != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: const Color(0xFFE8F8F2), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.success.withOpacity(.25))),
                    child: Row(children: [
                      const Icon(Icons.check_circle, color: AppColors.success),
                      const SizedBox(width: 10),
                      Expanded(child: Text('Password found: ${state.passwordFound}', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold))),
                    ]),
                  ),
                ],
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('COORDINATOR CONFIGURATION', style: TextStyle(color: AppColors.navy, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1)),
                    const SizedBox(height: 16),
                    ConnectionForm(
                      enabled: !connected && state.status != MobileWorkerStatus.connecting,
                      onConnect: (config) => context.read<MobileWorkerCubit>().connect(config),
                    ),
                    if (state.status == MobileWorkerStatus.connecting) ...[
                      const SizedBox(height: 12),
                      const Center(child: CircularProgressIndicator()),
                    ],
                  ]),
                ),
                const SizedBox(height: 18),
                const Text('Important: your phone and Coordinator PC must be on the same Wi-Fi network. Enter the PC LAN IPv4 address, not 127.0.0.1.', style: TextStyle(color: AppColors.muted, fontSize: 12, height: 1.5)),
                const SizedBox(height: 28),
              ],
            ),
          );
        },
      ),
    );
  }
}
