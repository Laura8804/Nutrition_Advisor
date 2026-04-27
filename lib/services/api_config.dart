import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  static const String _embeddedUsdaKey =
      'NTpamSlfZB9Ac5NS3DbN8IZeoTdFdxNgevZI6SGH';
  static const String _compileTimeUsdaKey = String.fromEnvironment(
    'REACT_APP_USDA_KEY',
    defaultValue: String.fromEnvironment(
      'USDA_API_KEY',
      defaultValue: _embeddedUsdaKey,
    ),
  );
  static const String _compileTimeGroqKey = String.fromEnvironment(
    'REACT_APP_GROQ_KEY',
    defaultValue: String.fromEnvironment(
      'GROQ_API_KEY',
      defaultValue: '',
    ),
  );
  static const String _compileTimeGroqModel = String.fromEnvironment(
    'GROQ_MODEL',
    defaultValue: 'llama-3.3-70b-versatile',
  );

  static String? _dotenvValue(String key) {
    try {
      final value = dotenv.env[key]?.trim();
      return value == null || value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  static String get usdaApiKey =>
      _compileTimeUsdaKey.trim().isNotEmpty
          ? _compileTimeUsdaKey
          : (_dotenvValue('REACT_APP_USDA_KEY') ??
              _dotenvValue('USDA_API_KEY') ??
              _embeddedUsdaKey);

  static String get groqApiKey =>
      _compileTimeGroqKey.trim().isNotEmpty
          ? _compileTimeGroqKey
          : (_dotenvValue('REACT_APP_GROQ_KEY') ??
              _dotenvValue('GROQ_API_KEY') ??
              '');

  static String get groqModel =>
      _dotenvValue('GROQ_MODEL') ?? _compileTimeGroqModel;

  static const String openFoodFactsBaseUrl = 'https://world.openfoodfacts.org';
  static const String usdaBaseUrl = 'https://api.nal.usda.gov/fdc/v1';
  static const String groqBaseUrl =
      'https://api.groq.com/openai/v1/chat/completions';

  static bool get hasUsdaKey => usdaApiKey.trim().isNotEmpty;
  static bool get hasGroqKey => groqApiKey.trim().isNotEmpty;
}
