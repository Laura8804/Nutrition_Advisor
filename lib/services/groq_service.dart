import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/parsed_food.dart';
import '../models/nutrition_analysis_result.dart';
import 'api_config.dart';

class GroqService {
  final http.Client _client;
  final String _apiKey;

  GroqService({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      _apiKey = apiKey ?? ApiConfig.groqApiKey;

  Future<String> getAdvice({
    required String userMessage,
    required String intent,
    required int age,
    required String gender,
    required double weightKg,
    required double heightM,
    required double bmi,
    required String bmiStatus,
    required double todayCalories,
    required List<String> healthConditions,
    required List<String> conversationHistory,
    NutritionAnalysisResult? analysis,
  }) async {
    if (_apiKey.trim().isEmpty) {
      throw Exception('Groq API key is missing.');
    }

    final systemPrompt = [
      'You are Nutrition Advisor, a strong conversational nutrition assistant for Ugandan users.',
      'Reply like a natural, thoughtful chat assistant and personalize your answer using the user profile and conversation context.',
      'Stay focused on nutrition, meals, calories, balanced eating, hydration, shopping ideas, and food recommendations.',
      'If the user asks an unrelated question, politely redirect them back to nutrition support.',
      'Use the conversation context so follow-up requests make sense.',
      'Do not provide medical diagnosis or claim certainty you do not have.',
      'Prefer plain conversational text.',
      'Do not use markdown bullets, headings, tables, or JSON unless the user explicitly asks for them.',
      'Never return placeholders, unfinished list markers, or a response that is only symbols.',
      'When suggesting what to eat, give a complete answer with specific meal ideas, portions when helpful, and a brief reason.',
      'If meal analysis data is available, use it naturally in the reply instead of sounding robotic.',
      'Keep answers concise, practical, and relevant to everyday nutrition.',
      'If the user logged a meal, explain the calorie result in a smooth conversational way.',
      'If the user asks what to eat, answer directly with smart meal guidance tailored to the available profile context.',
      'If the intent is acknowledgement, reply briefly and naturally.',
      'If details are missing, make a reasonable nutrition assumption and say it briefly.',
    ].join('\n');

    final userPrompt = [
      'Detected intent: $intent',
      'Current user message: $userMessage',
      'Recent conversation:',
      if (conversationHistory.isNotEmpty) ...conversationHistory else 'none',
      'User profile:',
      'Age: $age',
      'Gender: $gender',
      'Weight (kg): ${weightKg.toStringAsFixed(1)}',
      'Height (m): ${heightM.toStringAsFixed(2)}',
      'BMI: ${bmi.toStringAsFixed(1)}',
      if (analysis != null)
        'Latest analysis JSON: ${jsonEncode(analysis.toMap())}',
      'BMI status: $bmiStatus',
      'Today total calories so far: ${todayCalories.toStringAsFixed(0)}',
      'Health conditions: ${healthConditions.isEmpty ? 'none' : healthConditions.join(', ')}',
    ].join('\n');

    var result = await _createChatCompletion(
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      temperature: 0.3,
      maxCompletionTokens: 500,
    );
    var sanitized = _sanitizeResponse(result.text);

    if (_needsRetry(sanitized, finishReason: result.finishReason)) {
      result = await _createChatCompletion(
        systemPrompt: systemPrompt,
        userPrompt:
            '$userPrompt\n\nYour previous draft was incomplete. Answer again from the beginning in 2 to 4 complete sentences only.',
        temperature: 0.2,
        maxCompletionTokens: 300,
      );
      sanitized = _sanitizeResponse(result.text);
    }

    if (_needsRetry(sanitized, finishReason: result.finishReason)) {
      throw Exception(
        'Groq returned an incomplete response${result.finishReason == null ? '' : ' (${result.finishReason})'}.',
      );
    }

    return sanitized;
  }

  Future<bool> shouldAnalyzeMealText(String text) async {
    if (_apiKey.trim().isEmpty) {
      return false;
    }

    try {
      final result = await _createChatCompletion(
        systemPrompt: [
          'You classify whether a user message is a past or current meal log.',
          'Return JSON only with this exact shape: {"shouldAnalyze":true}.',
          'Set shouldAnalyze to true only when the message describes food or drink the user already consumed or is explicitly logging now.',
          'Set shouldAnalyze to false for greetings, unrelated chat, recommendations, future plans, or questions about what they should eat.',
        ].join('\n'),
        userPrompt: 'Message: $text',
        temperature: 0,
        maxCompletionTokens: 80,
      );
      return _parseShouldAnalyzeJson(result.text);
    } catch (_) {
      return false;
    }
  }

  Future<List<ParsedFood>> parseMealText(String text) async {
    if (_apiKey.trim().isEmpty) {
      return const [];
    }

    try {
      final result = await _createChatCompletion(
        systemPrompt: [
          'Extract foods from the user meal text.',
          'Return strict JSON only.',
          'Use this exact format:',
          '[{"food":"chapati","quantity":2,"unit":"pieces"}]',
          'If quantity is missing, use 1.',
          'If unit is missing, use "serving".',
          'Normalize food names to simple lowercase nouns.',
          'Correct obvious spelling mistakes like avacoda -> avocado.',
          'Convert plural foods to singular when natural, like bananas -> banana.',
          'Only extract foods the user already consumed or is explicitly logging.',
          'If the message asks for recommendations, meal ideas, or future foods to eat, return [].',
          'Do not include markdown or explanation.',
        ].join('\n'),
        userPrompt: 'Meal text: $text',
        temperature: 0.1,
        maxCompletionTokens: 250,
      );
      return _parseFoodsJson(result.text);
    } catch (_) {
      return const [];
    }
  }

  Future<_GroqResult> _createChatCompletion({
    required String systemPrompt,
    required String userPrompt,
    required double temperature,
    required int maxCompletionTokens,
  }) async {
    final response = await _client.post(
      Uri.parse(ApiConfig.groqBaseUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_apiKey',
      },
      body: jsonEncode({
        'model': ApiConfig.groqModel,
        'messages': [
          {
            'role': 'system',
            'content': systemPrompt,
          },
          {
            'role': 'user',
            'content': userPrompt,
          }
        ],
        'temperature': temperature,
        'max_completion_tokens': maxCompletionTokens,
      }),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Groq API error ${response.statusCode}: ${response.body}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    if (choices == null || choices.isEmpty) {
      throw Exception('Groq response did not contain choices.');
    }

    final firstChoice = choices.first as Map<String, dynamic>;
    final message = firstChoice['message'] as Map<String, dynamic>? ?? const {};
    final content = message['content']?.toString().trim() ?? '';

    return _GroqResult(
      text: content,
      finishReason: firstChoice['finish_reason']?.toString(),
    );
  }

  bool _parseShouldAnalyzeJson(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        return decoded['shouldAnalyze'] == true;
      }
    } catch (_) {
      final match = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (match == null) {
        return false;
      }

      try {
        final decoded = jsonDecode(match.group(0)!);
        return decoded is Map<String, dynamic> &&
            decoded['shouldAnalyze'] == true;
      } catch (_) {
        return false;
      }
    }

    return false;
  }

  List<ParsedFood> _parseFoodsJson(String text) {
    try {
      final decoded = jsonDecode(text);
      if (decoded is! List) {
        return const [];
      }

      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ParsedFood.fromMap)
          .where((item) => item.food.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      final match = RegExp(r'\[[\s\S]*\]').firstMatch(text);
      if (match == null) {
        return const [];
      }

      try {
        final decoded = jsonDecode(match.group(0)!);
        if (decoded is! List) {
          return const [];
        }

        return decoded
            .whereType<Map<String, dynamic>>()
            .map(ParsedFood.fromMap)
            .where((item) => item.food.isNotEmpty)
            .toList(growable: false);
      } catch (_) {
        return const [];
      }
    }
  }

  String _sanitizeResponse(String text) {
    final normalized = text.trim();
    if (normalized.isEmpty) {
      return '';
    }

    const invalidReplies = {'*', '-', '.', ':'};
    if (invalidReplies.contains(normalized)) {
      return '';
    }

    final withoutMarkdownBullets = normalized.replaceAll(
      RegExp(r'(^|\n)\s*[*-]\s*', multiLine: true),
      r'$1',
    ).trim();

    if (withoutMarkdownBullets.isEmpty || withoutMarkdownBullets.length < 8) {
      return '';
    }

    return withoutMarkdownBullets.replaceAll(RegExp(r'\n{3,}'), '\n\n');
  }

  bool _needsRetry(String text, {String? finishReason}) {
    if (text.isEmpty) {
      return true;
    }

    final normalizedFinishReason = finishReason?.toUpperCase();
    if (normalizedFinishReason != null && normalizedFinishReason != 'STOP') {
      return true;
    }

    final trimmed = text.trimRight();
    if (!RegExp(r'[.!?]"?$').hasMatch(trimmed)) {
      final lastWordMatch = RegExp(r'([A-Za-z]+)\W*$').firstMatch(trimmed);
      final lastWord = lastWordMatch?.group(1)?.toLowerCase() ?? '';
      const danglingWords = {
        'and',
        'or',
        'but',
        'with',
        'for',
        'from',
        'what',
        'your',
        'you',
        'about',
        'because',
        'if',
        'then',
        'to',
      };

      if (danglingWords.contains(lastWord)) {
        return true;
      }
    }

    return false;
  }
}

class _GroqResult {
  final String text;
  final String? finishReason;

  const _GroqResult({required this.text, required this.finishReason});
}
