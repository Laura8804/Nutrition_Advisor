import 'package:flutter_test/flutter_test.dart';
import 'package:nutrition_advisor/services/calorie_engine.dart';

void main() {
  final engine = CalorieEngine();

  test('Calculates calories from grams and calories per 100g', () {
    expect(engine.calculateCalories(200, 300), 600);
    expect(engine.calculateCalories(150, 89), 133.5);
  });

  test('Returns zero for invalid calorie inputs', () {
    expect(engine.calculateCalories(0, 300), 0);
    expect(engine.calculateCalories(200, 0), 0);
  });
}
