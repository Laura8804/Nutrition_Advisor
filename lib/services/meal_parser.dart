import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../models/parsed_food.dart';
import '../models/food_item.dart';
import 'groq_service.dart';

enum MealTextDecision { analyze, skip, unsure }

class MealParseResult {
  final List<FoodItem> foods;
  final List<ParsedFood> parsedFoods;
  final List<String> unknownTokens;

  const MealParseResult({
    required this.foods,
    required this.parsedFoods,
    required this.unknownTokens,
  });

  double get calories => foods.fold(0, (sum, f) => sum + f.calories);
  double get carbohydrates => foods.fold(0, (sum, f) => sum + f.carbohydrates);
  double get protein => foods.fold(0, (sum, f) => sum + f.protein);
  double get fat => foods.fold(0, (sum, f) => sum + f.fat);
  bool get isBalancedMeal => carbohydrates > 0 && protein > 0 && fat > 0;
}

class MealParser {
  static const _assetPath = 'lib/data/ugandan_foods.json';
  static const Map<String, double> _numberWords = {
    'a': 1,
    'an': 1,
    'one': 1,
    'two': 2,
    'three': 3,
    'four': 4,
    'five': 5,
    'six': 6,
    'seven': 7,
    'eight': 8,
    'nine': 9,
    'ten': 10,
    'half': 0.5,
  };

  static const Map<String, String> _foodAliases = {
    'beans': 'beans',
    'bananas': 'banana',
    'banana': 'banana',
    'avacoda': 'avocado',
    'avacado': 'avocado',
    'avocados': 'avocado',
    'eggs': 'egg',
    'chapatis': 'chapati',
    'beans stew': 'beans',
    'bean stew': 'beans',
    'fried eggs': 'egg',
    'boiled eggs': 'egg',
    'ground nuts': 'groundnuts',
    'irish potatoes': 'potato',
    'chips': 'fries',
    'sodas': 'soda',
  };

  static const Set<String> _units = {
    'piece',
    'pieces',
    'cup',
    'cups',
    'bottle',
    'bottles',
    'plate',
    'plates',
    'serving',
    'servings',
    'gram',
    'grams',
    'g',
    'kg',
    'kilogram',
    'kilograms',
    'ml',
    'liter',
    'liters',
  };

  static const List<String> _nonLogPatterns = [
    'recommend',
    'recommended',
    'suggest',
    'what should i eat',
    'what can i eat',
    'what to eat',
    'which food',
    'best food',
    'meal plan',
    'diet plan',
    'advise me what to eat',
    'help me choose',
    'can i eat',
    'should i eat',
  ];

  static const List<String> _mealLogSignals = [
    'i ate',
    'i have eaten',
    'i have had',
    'i had',
    'i drank',
    'i have drunk',
    'i took',
    'i have taken',
    'i consumed',
    'i have consumed',
    'i just ate',
    'i just had',
    'i just drank',
    'i just took',
    'for breakfast',
    'for lunch',
    'for dinner',
    'for supper',
    'my breakfast',
    'my lunch',
    'my dinner',
    'my supper',
  ];

  static const Set<String> _shortNonMealPhrases = {
    'hi',
    'hey',
    'hello',
    'yo',
    'ok',
    'okay',
    'thanks',
    'thank you',
    'good morning',
    'good afternoon',
    'good evening',
  };

  List<FoodItem>? _foodsCache;
  final GroqService _groqService;

  MealParser({http.Client? client, String? groqApiKey})
    : _groqService = GroqService(client: client, apiKey: groqApiKey);

  Future<List<FoodItem>> loadFoods() async {
    if (_foodsCache != null) {
      return _foodsCache!;
    }

    final jsonStr = await rootBundle.loadString(_assetPath);
    final raw = json.decode(jsonStr) as List<dynamic>;
    _foodsCache = raw
        .map((item) => FoodItem.fromMap(item as Map<String, dynamic>))
        .toList(growable: false);
    return _foodsCache!;
  }

  MealParseResult parseMealFromCatalog(String input, List<FoodItem> foods) {
    final dictionary = {for (final food in foods) food.name: food};
    final parsedFoods = _fallbackParseMealText(input);

    final matchedFoods = <FoodItem>[];
    final unknown = <String>[];

    for (final parsed in parsedFoods) {
      final food = dictionary[parsed.food];
      if (food != null) {
        matchedFoods.add(food);
      } else {
        unknown.add(parsed.food);
      }
    }

    if (matchedFoods.isEmpty && parsedFoods.isEmpty) {
      unknown.addAll(
        input
            .toLowerCase()
            .replaceAll(RegExp(r'[^a-z\s]'), ' ')
            .split(RegExp(r'\s+'))
            .where((t) => t.isNotEmpty),
      );
    }

    return MealParseResult(
      foods: matchedFoods,
      parsedFoods: parsedFoods,
      unknownTokens: unknown,
    );
  }

  Future<MealParseResult> parseMeal(String input) async {
    final foods = await loadFoods();
    final parsedFoods = await parseMealText(input);
    final dictionary = {for (final food in foods) food.name: food};
    final matchedFoods = <FoodItem>[];
    final unknown = <String>[];

    for (final parsed in parsedFoods) {
      final food = dictionary[parsed.food];
      if (food != null) {
        matchedFoods.add(food);
      } else {
        unknown.add(parsed.food);
      }
    }

    return MealParseResult(
      foods: matchedFoods,
      parsedFoods: parsedFoods,
      unknownTokens: unknown,
    );
  }

  bool shouldAnalyzeMealText(String text) {
    return _classifyMealText(text) == MealTextDecision.analyze;
  }

  Future<bool> shouldAnalyzeMealTextAsync(String text) async {
    final decision = _classifyMealText(text);
    if (decision != MealTextDecision.unsure) {
      return decision == MealTextDecision.analyze;
    }

    return true;
  }

  MealTextDecision _classifyMealText(String text) {
    final squashed = _normalizeForDecision(text);

    if (squashed.isEmpty) {
      return MealTextDecision.skip;
    }

    if (_shortNonMealPhrases.contains(squashed)) {
      return MealTextDecision.skip;
    }

    if (_nonLogPatterns.any(squashed.contains)) {
      return MealTextDecision.skip;
    }

    if (squashed.endsWith('?')) {
      return MealTextDecision.skip;
    }

    final startsWithQuestion = RegExp(
      r'^(what|which|can|could|should|would|will|do|does|is|are)\b',
    ).hasMatch(squashed);
    if (startsWithQuestion) {
      return MealTextDecision.skip;
    }

    if (!_hasExplicitConsumptionSignal(squashed)) {
      return MealTextDecision.skip;
    }

    final parsedFoods = _fallbackParseMealText(text);
    if (parsedFoods.isNotEmpty) {
      return MealTextDecision.analyze;
    }

    return MealTextDecision.unsure;
  }

  String _normalizeForDecision(String text) {
    final normalized = text.toLowerCase().trim();
    final compact = normalized.replaceAll(RegExp(r'[^a-z0-9\s?]'), ' ');
    return compact.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  bool _hasExplicitConsumptionSignal(String squashed) {
    if (_mealLogSignals.any(squashed.contains)) {
      return true;
    }

    return RegExp(
      r'\bi\s+(ate|had|have eaten|have had|drank|have drunk|took|have taken|consumed|have consumed|just ate|just had|just drank|just took)\b',
    ).hasMatch(squashed);
  }

  Future<List<ParsedFood>> parseMealText(String text) async {
    if (!await shouldAnalyzeMealTextAsync(text)) {
      return const [];
    }

    try {
      final parsed = await _groqService.parseMealText(text);
      if (parsed.isNotEmpty) {
        return parsed;
      }
    } catch (_) {
      // Fall back to local parsing below.
    }

    return _fallbackParseMealText(text);
  }

  List<ParsedFood> _fallbackParseMealText(String text) {
    final lowered = text.toLowerCase();
    final normalized = lowered
        .replaceAll(RegExp(r'\bi have eaten\b'), '')
        .replaceAll(RegExp(r'\bi ate\b'), '')
        .replaceAll(RegExp(r'\bi had\b'), '')
        .replaceAll(RegExp(r'\bfor breakfast\b'), '')
        .replaceAll(RegExp(r'\bfor lunch\b'), '')
        .replaceAll(RegExp(r'\bfor supper\b'), '')
        .replaceAll(RegExp(r'\bfor dinner\b'), '')
        .replaceAll(RegExp(r'\bhad\b'), '')
        .replaceAll(RegExp(r'\bdrank\b'), '')
        .replaceAll(RegExp(r'\bwith\b'), ',')
        .replaceAll(RegExp(r'\bplus\b'), ',')
        .replaceAll(RegExp(r'\balongside\b'), ',')
        .replaceAll(RegExp(r'\band\b'), ',')
        .replaceAll(RegExp(r'[^a-z0-9,\s]'), ' ');

    final parts = normalized
        .split(',')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);

    final parsed = <ParsedFood>[];

    for (final part in parts) {
      final clean = part.trim();
      if (clean.isEmpty) {
        continue;
      }

      final wordsQuantityMatch = RegExp(
        r'^(a|an|one|two|three|four|five|six|seven|eight|nine|ten|half)\b',
      ).firstMatch(clean);

      final normalizedWithNumbers = wordsQuantityMatch == null
          ? clean
          : clean.replaceFirst(
              wordsQuantityMatch.group(1)!,
              _numberWords[wordsQuantityMatch.group(1)!]!.toString(),
            );

      final tokens = normalizedWithNumbers
          .split(RegExp(r'\s+'))
          .where((token) => token.isNotEmpty)
          .toList(growable: true);

      tokens.removeWhere(
        (token) => {
          'i',
          'have',
          'eaten',
          'small',
          'medium',
          'large',
          'some',
          'my',
          'the',
          'of',
        }.contains(token),
      );

      double quantity = 1;
      var unit = 'serving';

      if (tokens.isNotEmpty) {
        final maybeQuantity = double.tryParse(tokens.first);
        if (maybeQuantity != null) {
          quantity = maybeQuantity;
          tokens.removeAt(0);
        }
      }

      if (tokens.isNotEmpty && _units.contains(tokens.first)) {
        unit = tokens.removeAt(0);
      }

      var food = tokens.join(' ').trim();

      food = _canonicalizeFood(food);

      if (food.isEmpty) {
        continue;
      }

      parsed.add(ParsedFood(food: food, quantity: quantity, unit: unit));
    }

    return parsed;
  }

  String _canonicalizeFood(String value) {
    final normalized = value.toLowerCase().trim();
    if (_foodAliases.containsKey(normalized)) {
      return _foodAliases[normalized]!;
    }

    if (normalized.endsWith('es') && normalized.length > 4) {
      final singular = normalized.substring(0, normalized.length - 2);
      if (_foodAliases.containsKey(singular)) {
        return _foodAliases[singular]!;
      }
    }

    if (normalized.endsWith('s') && normalized.length > 3) {
      return normalized.substring(0, normalized.length - 1);
    }

    return normalized;
  }
}
