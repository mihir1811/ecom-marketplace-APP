/// Central API host configuration for catalog HTTP calls.
abstract final class ApiConfig {
  /// Override via `.env` / CI: `--dart-define-from-file=.env`
  /// or `--dart-define=API_BASE_URL=https://host/api/v1`.
  ///
  /// Default is the production API over HTTPS so release builds work without
  /// dart-defines. Localhost only works on the machine running the backend.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.gemworld.in/api/v1',
  );

  /// Optional explicit Socket.IO origin (`--dart-define=SOCKET_BASE_URL=...`).
  static const String _socketOverride = String.fromEnvironment(
    'SOCKET_BASE_URL',
  );

  /// Socket.IO origin: the API host without `/api/v1`, so production is
  /// `https://api.gemworld.in` (wss through nginx, same TLS as REST).
  static String get socketBaseUrl {
    if (_socketOverride.isNotEmpty) return _socketOverride;
    final uri = Uri.parse(baseUrl);
    final path = uri.path.replaceAll(RegExp(r'/api/v1/?$'), '');
    return uri
        .replace(path: path.isEmpty ? '' : path)
        .toString()
        .replaceAll(RegExp(r'/$'), '');
  }

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
