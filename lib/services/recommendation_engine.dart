import '../models/user_profile.dart';

class RecommendationEngine {
  static List<String> generate({
    required UserProfile profile,
    required double bmi,
    required String bmiStatus,
    required double dailyCalories,
    required bool isBalancedMeal,
  }) {
    final recommendations = <String>[];

    if (bmi > 25) {
      recommendations.add(
        'Your BMI is $bmiStatus. Focus on portion control and lower-calorie cooking methods.',
      );
    } else if (bmi < 18.5) {
      recommendations.add(
        'You are underweight. Add nutrient-dense foods like groundnuts, beans, eggs, and avocado.',
      );
    } else {
      recommendations.add(
        'Your BMI is in a healthy range. Keep your meals balanced and active lifestyle consistent.',
      );
    }

    final conditions = profile.healthConditions
        .map((e) => e.toLowerCase())
        .toList();
    if (conditions.contains('diabetes')) {
      recommendations.add(
        'With diabetes, reduce sugary drinks and refined carbs; pair carbs with fiber and protein.',
      );
    }
    if (conditions.contains('hypertension')) {
      recommendations.add(
        'With hypertension, reduce salt and choose more vegetables, fruits, and legumes.',
      );
    }
    if (conditions.contains('ulcers')) {
      recommendations.add(
        'With ulcers, prefer mild foods and regular meals; avoid very spicy foods, excess caffeine, and long gaps without eating.',
      );
    }

    if (dailyCalories > 2500) {
      recommendations.add(
        'Your calories are above target today. Consider lighter dinner and hydration.',
      );
    } else if (dailyCalories < 1400) {
      recommendations.add(
        'Your calories are quite low today. Add a balanced snack to meet energy needs.',
      );
    }

    if (isBalancedMeal) {
      recommendations.add(
        'Good job. This meal looks balanced with energy and body-building nutrients.',
      );
    } else {
      recommendations.add(
        'Try combining a starch, protein, and vegetables for a more balanced plate.',
      );
    }

    recommendations.add(
      'This app gives nutrition guidance only and does not provide medical diagnosis.',
    );
    return recommendations;
  }
}
