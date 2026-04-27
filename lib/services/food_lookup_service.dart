import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/food_lookup_result.dart';
import 'api_config.dart';

class FoodLookupService {
  final http.Client _client;
  final Map<String, FoodLookupResult> _cache = {};

  FoodLookupService({http.Client? client}) : _client = client ?? http.Client();

  Future<FoodLookupResult?> findFood(String foodName) async {
    final normalized = _normalize(foodName);
    if (normalized.isEmpty) {
      return null;
    }

    final cached = _cache[normalized];
    if (cached != null) {
      return cached;
    }

    final openFoodFactsResult = await _lookupOpenFoodFacts(normalized);
    if (openFoodFactsResult != null) {
      _cache[normalized] = openFoodFactsResult;
      return openFoodFactsResult;
    }

    final usdaResult = await _lookupUsda(normalized);
    if (usdaResult != null) {
      _cache[normalized] = usdaResult;
      return usdaResult;
    }

    return null;
  }

  Future<FoodLookupResult?> _lookupOpenFoodFacts(String foodName) async {
    try {
      final uri = Uri.parse('${ApiConfig.openFoodFactsBaseUrl}/cgi/search.pl')
          .replace(
            queryParameters: {
              'search_terms': foodName,
              'search_simple': '1',
              'action': 'process',
              'json': '1',
              'page_size': '10',
              'fields': 'product_name,product_name_en,nutriments',
            },
          );

      final response = await _client.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final products = (decoded['products'] as List<dynamic>? ?? const []);

      for (final product in products) {
        final map = product as Map<String, dynamic>;
        final nutriments =
            map['nutriments'] as Map<String, dynamic>? ?? const {};
        final caloriesValue =
            nutriments['energy-kcal_100g'] ??
            nutriments['energy-kcal_value'] ??
            nutriments['energy-kcal'];

        final caloriesPer100g = caloriesValue is num
            ? caloriesValue.toDouble()
            : double.tryParse(caloriesValue?.toString() ?? '');

        if (caloriesPer100g == null || caloriesPer100g <= 0) {
          continue;
        }

        final name =
            (map['product_name_en'] as String? ??
                    map['product_name'] as String? ??
                    foodName)
                .trim();

        return FoodLookupResult(
          name: name,
          caloriesPer100g: caloriesPer100g,
          source: 'Open Food Facts',
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  Future<FoodLookupResult?> _lookupUsda(String foodName) async {
    if (!ApiConfig.hasUsdaKey) {
      return null;
    }

    try {
      final uri = Uri.parse('${ApiConfig.usdaBaseUrl}/foods/search').replace(
        queryParameters: {
          'api_key': ApiConfig.usdaApiKey,
          'query': foodName,
          'pageSize': '10',
        },
      );

      final response = await _client.get(uri);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final foods = decoded['foods'] as List<dynamic>? ?? const [];

      for (final item in foods) {
        final map = item as Map<String, dynamic>;
        final caloriesPer100g = _extractUsdaCalories(map);
        if (caloriesPer100g == null || caloriesPer100g <= 0) {
          continue;
        }

        final name = (map['description'] as String? ?? foodName).trim();
        return FoodLookupResult(
          name: name,
          caloriesPer100g: caloriesPer100g,
          source: 'USDA',
        );
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  double? _extractUsdaCalories(Map<String, dynamic> food) {
    final labelNutrients = food['labelNutrients'] as Map<String, dynamic>?;
    final labelCalories = labelNutrients?['calories'] as Map<String, dynamic>?;
    final labelValue = labelCalories?['value'];
    if (labelValue is num && labelValue > 0) {
      return labelValue.toDouble();
    }

    final nutrients = food['foodNutrients'] as List<dynamic>? ?? const [];
    for (final nutrient in nutrients) {
      final map = nutrient as Map<String, dynamic>;
      final name = (map['nutrientName'] as String? ?? '').toLowerCase();
      final unit = (map['unitName'] as String? ?? '').toUpperCase();
      final value = map['value'];

      if (name == 'energy' && unit == 'KCAL' && value is num && value > 0) {
        return value.toDouble();
      }
    }

    return null;
  }

  String _normalize(String value) {
    return value.toLowerCase().trim();
  }
}
