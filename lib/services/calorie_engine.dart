class CalorieEngine {
  double calculateCalories(double grams, double caloriesPer100g) {
    if (grams <= 0 || caloriesPer100g <= 0) {
      return 0;
    }

    final calories = (grams / 100) * caloriesPer100g;
    if (calories.isNaN || calories.isInfinite) {
      return 0;
    }

    return double.parse(calories.toStringAsFixed(2));
  }
}
