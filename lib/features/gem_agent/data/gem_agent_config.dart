import 'dart:convert';

/// Gem Agent runtime settings, supplied at build time through
/// `--dart-define-from-file=.env` (see `.env.example`). Nothing is hardcoded.
///
/// Production: set `GEM_AGENT_PROXY_AUTH=true` and point
/// `GEM_AGENT_BASE_URL` at the GemWorld backend's OpenAI-compatible proxy.
/// The app then sends the user's GemWorld session token instead of a
/// provider key, and no model key ships inside the app binary (anything
/// compiled in can be extracted from the APK / IPA).
class GemAgentConfig {
  const GemAgentConfig({
    required this.apiKey,
    required this.model,
    required this.baseUrl,
    this.reasoningEffort = 'none',
    this.enabled = true,
    this.proxyAuth = false,
    this.maxOutputTokens = 700,
  });

  factory GemAgentConfig.fromEnvironment() => GemAgentConfig(
    apiKey: _keyFromEnvironment(),
    model: const String.fromEnvironment(
      'GEM_AGENT_MODEL',
      defaultValue: 'gpt-6-luna',
    ),
    baseUrl: const String.fromEnvironment(
      'GEM_AGENT_BASE_URL',
      defaultValue: 'https://api.openai.com/v1',
    ),
    reasoningEffort: const String.fromEnvironment(
      'GEM_AGENT_REASONING_EFFORT',
      defaultValue: 'none',
    ),
    enabled: const bool.fromEnvironment(
      'GEM_AGENT_ENABLED',
      defaultValue: true,
    ),
    proxyAuth: const bool.fromEnvironment('GEM_AGENT_PROXY_AUTH'),
    maxOutputTokens: const int.fromEnvironment(
      'GEM_AGENT_MAX_OUTPUT_TOKENS',
      defaultValue: 700,
    ),
  );

  /// `flutter run --dart-define-from-file=.env` passes OPENAI_API_KEY as is.
  /// Release builds (scripts/build_release_apk.ps1) pass it XOR-masked as
  /// OPENAI_API_KEY_MASKED + OPENAI_API_KEY_PAD, so the binary holds no
  /// plain `sk-...` string for automated APK secret scrapers. This only
  /// deters scraping: a determined reverse engineer can still recover the
  /// key, so keep it on a capped, rotatable OpenAI project key (or switch to
  /// [proxyAuth]).
  static String _keyFromEnvironment() {
    const plain = String.fromEnvironment('OPENAI_API_KEY');
    if (plain.isNotEmpty) return plain;
    const masked = String.fromEnvironment('OPENAI_API_KEY_MASKED');
    const pad = String.fromEnvironment('OPENAI_API_KEY_PAD');
    if (masked.isEmpty || pad.isEmpty) return '';
    try {
      final m = base64.decode(masked);
      final p = base64.decode(pad);
      if (m.length != p.length) return '';
      return utf8.decode([for (var i = 0; i < m.length; i++) m[i] ^ p[i]]);
    } on FormatException {
      return '';
    }
  }

  final String apiKey;
  final String model;

  /// OpenAI-compatible base URL; point at a proxy to keep the key off-device.
  final String baseUrl;

  /// Sent as `reasoning_effort`. Reasoning models only allow function tools
  /// on Chat Completions with `none`; empty omits the field for models that
  /// do not accept it.
  final String reasoningEffort;

  /// Build-time kill switch. Off hides nothing in the UI but every model
  /// turn answers "unavailable"; local answers keep working.
  final bool enabled;

  /// Authenticate to [baseUrl] with the signed-in user's GemWorld token
  /// (backend proxy) instead of [apiKey].
  final bool proxyAuth;

  /// Upper bound on generated tokens per model call (cost / runaway guard).
  /// Zero omits the field.
  final int maxOutputTokens;

  bool get isConfigured =>
      enabled && (proxyAuth ? baseUrl.isNotEmpty : apiKey.isNotEmpty);

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 45);

  /// Transient failures (429, 5xx, timeouts) are retried this many times.
  static const int retries = 1;
}
