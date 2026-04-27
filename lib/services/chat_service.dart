import '../models/chat_message.dart';
import '../models/nutrition_analysis_result.dart';
import '../models/user_profile.dart';
import 'bmi_calculator.dart';
import 'groq_service.dart';

enum ChatIntent {
  mealLog,
  acknowledgement,
  nutritionQuestion,
}

class ChatAdviceResult {
  final String aiMessage;

  const ChatAdviceResult({
    required this.aiMessage,
  });
}

class ChatService {
  final GroqService _groqService = GroqService();

  ChatIntent _detectIntent(String message, {required bool hasMealData}) {
    final normalized = message.toLowerCase().trim();
    final compact = normalized.replaceAll(RegExp(r'[^a-z\s]'), '').trim();

    const acknowledgements = {
      'ok',
      'okay',
      'thanks',
      'thank you',
      'alright',
      'fine',
      'noted',
      'cool',
      'great',
      'good',
      'sure',
      'k',
    };

    if (acknowledgements.contains(compact)) {
      return ChatIntent.acknowledgement;
    }

    if (hasMealData) {
      return ChatIntent.mealLog;
    }

    return ChatIntent.nutritionQuestion;
  }

  Future<ChatAdviceResult> generateAdvice({
    required UserProfile profile,
    required double todayCalories,
    required String userMessage,
    required List<ChatMessage> conversationHistory,
    NutritionAnalysisResult? analysis,
  }) async {
    final bmi = BmiCalculator.calculate(profile.weightKg, profile.heightM);
    final bmiStatus = BmiCalculator.classify(bmi);
    final intent = _detectIntent(userMessage, hasMealData: analysis != null);

    final history = conversationHistory
        .take(conversationHistory.length > 8 ? 8 : conversationHistory.length)
        .map(
          (message) =>
              '${message.isUser ? 'User' : 'Advisor'}: ${message.text}',
        )
        .toList(growable: false);

    String aiMessage;
    try {
      aiMessage = await _groqService.getAdvice(
        userMessage: userMessage,
        intent: intent.name,
        age: profile.age,
        gender: profile.gender,
        weightKg: profile.weightKg,
        heightM: profile.heightM,
        bmi: bmi,
        bmiStatus: bmiStatus,
        todayCalories: todayCalories,
        healthConditions: profile.healthConditions,
        conversationHistory: history,
        analysis: intent == ChatIntent.acknowledgement ? null : analysis,
      );
    } catch (error) {
      aiMessage =
          'I could not generate a smart reply right now. Please try asking again in a moment.\n\nError: $error';
    }

    return ChatAdviceResult(aiMessage: aiMessage);
  }
}
