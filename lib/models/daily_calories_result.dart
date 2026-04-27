import 'meal_entry.dart';

class DailyCaloriesResult {
  final double totalCalories;
  final List<MealEntry> foods;

  const DailyCaloriesResult({required this.totalCalories, required this.foods});
}
