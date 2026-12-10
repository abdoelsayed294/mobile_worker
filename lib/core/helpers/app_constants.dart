class AppConstants {
  AppConstants._();
  static const int defaultCoordinatorPort = 50000;
  static const String defaultCharset = 'abcdefghijklmnopqrstuvwxyz0123456789';
  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration heartbeatInterval = Duration(seconds: 1);
}
