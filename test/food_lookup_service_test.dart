import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrition_advisor/services/food_lookup_service.dart';

void main() {
  test('Uses Open Food Facts result when calories are available', () async {
    final client = MockClient((request) async {
      if (request.url.host.contains('openfoodfacts')) {
        return http.Response(
          jsonEncode({
            'products': [
              {
                'product_name': 'Chapati',
                'nutriments': {'energy-kcal_100g': 300},
              },
            ],
          }),
          200,
        );
      }

      fail('USDA should not be called when Open Food Facts succeeds');
    });

    final service = FoodLookupService(client: client);
    final result = await service.findFood('chapati');

    expect(result, isNotNull);
    expect(result!.name, 'Chapati');
    expect(result.caloriesPer100g, 300);
    expect(result.source, 'Open Food Facts');
  });

  test(
    'Falls back to USDA when Open Food Facts has no valid calories',
    () async {
      final client = MockClient((request) async {
        if (request.url.host.contains('openfoodfacts')) {
          return http.Response(
            jsonEncode({
              'products': [
                {
                  'product_name': 'Beans',
                  'nutriments': {'energy-kcal_100g': 0},
                },
              ],
            }),
            200,
          );
        }

        if (request.url.host.contains('nal.usda.gov')) {
          return http.Response(
            jsonEncode({
              'foods': [
                {
                  'description': 'Beans, cooked',
                  'foodNutrients': [
                    {
                      'nutrientName': 'Energy',
                      'unitName': 'KCAL',
                      'value': 127,
                    },
                  ],
                },
              ],
            }),
            200,
          );
        }

        return http.Response('Not found', 404);
      });

      final service = FoodLookupService(client: client);
      final result = await service.findFood('beans');

      expect(result, isNotNull);
      expect(result!.name, 'Beans, cooked');
      expect(result.caloriesPer100g, 127);
      expect(result.source, 'USDA');
    },
  );

  test('Returns null when all food lookups fail', () async {
    final client = MockClient((request) async => http.Response('{}', 500));
    final service = FoodLookupService(client: client);

    final result = await service.findFood('unknown meal');

    expect(result, isNull);
  });
}
