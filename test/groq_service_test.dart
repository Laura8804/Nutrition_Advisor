import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrition_advisor/models/nutrition_analysis_result.dart';
import 'package:nutrition_advisor/services/groq_service.dart';

void main() {
  test('GroqService returns generated advice text', () async {
    final client = MockClient((request) async {
      expect(request.headers['authorization'], startsWith('Bearer '));
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'finish_reason': 'stop',
              'message': {
                'content': 'This meal is a good energy source. Add protein.',
              },
            },
          ],
        }),
        200,
      );
    });

    final service = GroqService(client: client, apiKey: 'test-key');
    final response = await service.getAdvice(
      userMessage: 'I ate chapati',
      intent: 'mealLog',
      age: 28,
      gender: 'female',
      weightKg: 62,
      heightM: 1.65,
      bmi: 22.8,
      bmiStatus: 'Normal',
      todayCalories: 600,
      healthConditions: const [],
      conversationHistory: const ['User: I ate chapati'],
      analysis: const NutritionAnalysisResult(
        foods: [
          NutritionAnalysisFood(
            name: 'chapati',
            grams: 200,
            calories: 600,
            quantity: 2,
            unit: 'pieces',
            source: 'USDA',
          ),
        ],
        totalCalories: 600,
        recommendedCalories: 2000,
        status: 'under',
        difference: -1400,
        dateKey: '2026-04-10',
      ),
    );

    expect(response, contains('good energy source'));
  });

  test('GroqService throws on bad API status', () async {
    final client = MockClient((request) async => http.Response('failure', 500));

    final service = GroqService(client: client, apiKey: 'test-key');

    expect(
      () => service.getAdvice(
        userMessage: 'I ate chapati',
        intent: 'mealLog',
        age: 28,
        gender: 'female',
        weightKg: 62,
        heightM: 1.65,
        bmi: 22.8,
        bmiStatus: 'Normal',
        todayCalories: 600,
        healthConditions: const [],
        conversationHistory: const [],
      ),
      throwsException,
    );
  });

  test('GroqService retries when Groq returns an incomplete draft', () async {
    var callCount = 0;
    final client = MockClient((request) async {
      callCount++;

      if (callCount == 1) {
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'finish_reason': 'stop',
                'message': {
                  'content': 'Thanks for letting me know about your meal!\n\nFrom what you',
                },
              },
            ],
          }),
          200,
        );
      }

      return http.Response(
        jsonEncode({
          'choices': [
            {
              'finish_reason': 'stop',
              'message': {
                'content':
                    'Thanks for sharing your meal. Two sweet potatoes and a cup of milk give you a decent mix of energy and some protein, but adding eggs, beans, or groundnuts later would make the day more balanced.',
              },
            },
          ],
        }),
        200,
      );
    });

    final service = GroqService(client: client, apiKey: 'test-key');
    final response = await service.getAdvice(
      userMessage: 'I have eaten 2 sweet potatoes and taken a cup of milk',
      intent: 'mealLog',
      age: 28,
      gender: 'female',
      weightKg: 62,
      heightM: 1.65,
      bmi: 22.8,
      bmiStatus: 'Normal',
      todayCalories: 600,
      healthConditions: const [],
      conversationHistory: const [],
    );

    expect(callCount, 2);
    expect(response, isNot(contains('From what you')));
    expect(response, contains('sweet potatoes'));
  });
}
