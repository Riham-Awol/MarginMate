/// Build-time configuration, passed with `--dart-define`.
///
/// Example (Android emulator talking to the API on your PC):
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api/v1
class AppConfig {
  const AppConfig._();

  /// `10.0.2.2` is how the Android emulator reaches `localhost` on the host PC.
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://10.0.2.2:4000/api/v1');

  /// Shown in More → About and sent when registering the device.
  static const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '0.1.0');

  static const connectTimeout = Duration(seconds: 15);
  static const receiveTimeout = Duration(seconds: 30);
}
