import 'package:flutter_test/flutter_test.dart';
import 'package:nutrition_advisor/services/bmi_calculator.dart';

void main() {
  test('BMI calculation and classification', () {
    final bmi = BmiCalculator.calculate(70, 1.75);
    expect(bmi.toStringAsFixed(1), '22.9');
    expect(BmiCalculator.classify(bmi), 'Normal');
  });

  test('BMI classification boundaries', () {
    expect(BmiCalculator.classify(18.4), 'Underweight');
    expect(BmiCalculator.classify(24.9), 'Normal');
    expect(BmiCalculator.classify(29.9), 'Overweight');
    expect(BmiCalculator.classify(30), 'Obese');
  });
}
