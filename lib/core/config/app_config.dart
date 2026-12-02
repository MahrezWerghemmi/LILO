class AppConfig {
  AppConfig._();

  // Override with --dart-define=API_URL=... when running on a phone or web.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://172.16.28.195:8088',
  );
  static const Duration requestTimeout = Duration(seconds: 20);
}
