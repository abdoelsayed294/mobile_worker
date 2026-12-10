import 'package:flutter/material.dart';
import 'core/di/injection.dart';
import 'mobile_worker_app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();
  runApp(const MobileWorkerApp());
}
