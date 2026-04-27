import 'package:flutter_test/flutter_test.dart';
import 'package:nutrition_advisor/models/food_item.dart';
import 'package:nutrition_advisor/services/meal_parser.dart';

void main() {
  final parser = MealParser();
  final catalog = [
    const FoodItem(
      name: 'matooke',
      calories: 120,
      carbohydrates: 25,
      protein: 2,
      fat: 0.5,
    ),
    const FoodItem(
      name: 'beans',
      calories: 230,
      carbohydrates: 40,
      protein: 8,
      fat: 3,
    ),
    const FoodItem(
      name: 'rice',
      calories: 200,
      carbohydrates: 45,
      protein: 4,
      fat: 2,
    ),
    const FoodItem(
      name: 'banana',
      calories: 89,
      carbohydrates: 23,
      protein: 1.1,
      fat: 0.3,
    ),
    const FoodItem(
      name: 'avocado',
      calories: 160,
      carbohydrates: 9,
      protein: 2,
      fat: 15,
    ),
    const FoodItem(
      name: 'soda',
      calories: 42,
      carbohydrates: 10.6,
      protein: 0,
      fat: 0,
    ),
    const FoodItem(
      name: 'egg',
      calories: 155,
      carbohydrates: 1.1,
      protein: 13,
      fat: 11,
    ),
  ];

  test('Parse known Ugandan foods from free text', () {
    final result = parser.parseMealFromCatalog(
      'I ate matooke and beans',
      catalog,
    );
    expect(result.foods.length, 2);
    expect(result.calories, 350);
  });

  test('Fallback parser handles quantity words and spelling cleanup', () {
    final result = parser.parseMealFromCatalog(
      'For breakfast I had two bananas and avacoda',
      catalog,
    );

    expect(result.parsedFoods.length, 2);
    expect(result.parsedFoods.first.food, 'banana');
    expect(result.parsedFoods.first.quantity, 2);
    expect(result.parsedFoods.last.food, 'avocado');
  });

  test('Fallback parser handles bottles and plural foods', () {
    final result = parser.parseMealFromCatalog(
      'I drank 1 bottle soda and 2 eggs',
      catalog,
    );

    expect(result.parsedFoods.length, 2);
    expect(result.parsedFoods.first.food, 'soda');
    expect(result.parsedFoods.first.unit, 'bottle');
    expect(result.parsedFoods.last.food, 'egg');
    expect(result.parsedFoods.last.quantity, 2);
  });

  test('Unknown foods are tracked when no match found', () {
    final result = parser.parseMealFromCatalog('I ate pizza today', catalog);
    expect(result.foods, isEmpty);
    expect(result.unknownTokens, contains('pizza today'));
  });

  test('Recommendation requests are not treated as meal logs', () {
    const messages = [
      'recommend what to eat today',
      'what should i eat today?',
      'can you suggest lunch for me',
      'give me a meal plan for today',
      'which food is best for dinner tonight?',
      'should i eat irish today',
      'hey',
      '.',
      'what should take as lunch',
      'focus on breakfast',
      'chapati',
      '2 bananas and avocado',
    ];

    for (final message in messages) {
      expect(
        parser.shouldAnalyzeMealText(message),
        isFalse,
        reason:
            'Expected "$message" to be treated as a recommendation request.',
      );
    }
  });

  test('Actual meal logs are still treated as meal logs', () {
    const messages = [
      'I ate 2 chapati and beans',
      'for breakfast I had 2 eggs and tea',
      'I drank 1 bottle soda',
      'I have taken tea and milk',
      'I consumed rice and beans',
    ];

    for (final message in messages) {
      expect(
        parser.shouldAnalyzeMealText(message),
        isTrue,
        reason: 'Expected "$message" to be treated as a meal log.',
      );
    }
  });

  test('Explicit meal logs without local parse support still qualify for AI parsing', () async {
    expect(
      await parser.shouldAnalyzeMealTextAsync('I have taken porridge'),
      isTrue,
    );
  });
}
