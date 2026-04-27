class BmiCalculator {
  static double calculate(double weightKg, double heightM) {
    if (heightM <= 0) {
      throw ArgumentError('Height must be greater than 0');
    }
    return weightKg / (heightM * heightM);
  }

  static String classify(double bmi) {
    if (bmi < 18.5) return 'Underweight';
    if (bmi < 25) return 'Normal';
    if (bmi < 30) return 'Overweight';
    return 'Obese';
  }
}
