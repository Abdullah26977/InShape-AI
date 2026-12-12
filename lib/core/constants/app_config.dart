/// Central runtime configuration.
///
/// Pass the Gemini API key at launch without hardcoding secrets:
/// `flutter run --dart-define=GEMINI_API_KEY=your_key`
abstract final class AppConfig {
  static const String _envGeminiKey =
      String.fromEnvironment('GEMINI_API_KEY');

  static const String geminiModelName = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-2.5-flash',
  );

  static String? _runtimeGeminiKeyOverride;

  static String get geminiApiKey {
    final override = _runtimeGeminiKeyOverride?.trim();
    if (override != null && override.isNotEmpty) {
      return override;
    }
    return _envGeminiKey.trim();
  }

  static bool get hasGeminiApiKey => geminiApiKey.isNotEmpty;

  static void setRuntimeGeminiKeyOverride(String? key) {
    _runtimeGeminiKeyOverride = key?.trim();
  }
}
