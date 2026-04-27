import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrition_advisor/services/meal_parser.dart';

void main() {
  test('parseMealText uses Groq JSON response when valid', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content':
                    '[{"food":"chapati","quantity":2,"unit":"pieces"},{"food":"beans","quantity":1,"unit":"cup"}]',
              },
            },
          ],
        }),
        200,
      );
    });

    final parser = MealParser(client: client, groqApiKey: 'test-key');
    final result = await parser.parseMealText('I ate 2 chapati and beans');

    expect(result.length, 2);
    expect(result.first.food, 'chapati');
    expect(result.first.quantity, 2);
    expect(result.first.unit, 'pieces');
    expect(result.last.food, 'beans');
  });

  test('parseMealText falls back when Groq returns invalid JSON', () async {
    final client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': 'Here is your answer: bananas and avacoda',
              },
            },
          ],
        }),
        200,
      );
    });

    final parser = MealParser(client: client, groqApiKey: 'test-key');
    final result = await parser.parseMealText(
      'I have eaten two bananas and avacoda',
    );

    expect(result.length, 2);
    expect(result.first.food, 'banana');
    expect(result.first.quantity, 2);
    expect(result.last.food, 'avocado');
  });

  test(
    'parseMealText ignores recommendation-style prompts before API parsing',
    () async {
      var requestCount = 0;
      final client = MockClient((request) async {
        requestCount++;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': '[{"food":"chapati","quantity":2,"unit":"pieces"}]',
                },
              },
            ],
          }),
          200,
        );
      });

      final parser = MealParser(client: client, groqApiKey: 'test-key');
      final result = await parser.parseMealText('recommend what to eat today');

      expect(result, isEmpty);
      expect(requestCount, 0);
    },
  );

  test('parseMealText ignores non-log food prompts from the screenshot cases', () async {
    var requestCount = 0;
    final client = MockClient((request) async {
      requestCount++;
      return http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {
                'content': '[{"food":"chapati","quantity":1,"unit":"piece"}]',
              },
            },
          ],
        }),
        200,
      );
    });

    final parser = MealParser(client: client, groqApiKey: 'test-key');

    expect(await parser.parseMealText('what should take as lunch'), isEmpty);
    expect(await parser.parseMealText('focus on breakfast'), isEmpty);
    expect(await parser.parseMealText('.'), isEmpty);
    expect(requestCount, 0);
  });
}
