class NutritionAnalysisFood {
  final String name;
  final double grams;
  final double calories;
  final double quantity;
  final String unit;
  final String source;

  const NutritionAnalysisFood({
    required this.name,
    required this.grams,
    required this.calories,
    required this.quantity,
    required this.unit,
    required this.source,
  });

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'grams': grams,
      'calories': calories,
      'quantity': quantity,
      'unit': unit,
      'source': source,
    };
  }
}

class NutritionAnalysisResult {
  final List<NutritionAnalysisFood> foods;
  final double totalCalories;
  final double recommendedCalories;
  final String status;
  final double difference;
  final String dateKey;

  const NutritionAnalysisResult({
    required this.foods,
    required this.totalCalories,
    required this.recommendedCalories,
    required this.status,
    required this.difference,
    required this.dateKey,
  });

  Map<String, dynamic> toMap() {
    return {
      'foods': foods.map((food) => food.toMap()).toList(growable: false),
      'total_calories': totalCalories,
      'recommended_calories': recommendedCalories,
      'status': status,
      'difference': difference,
      'date': dateKey,
    };
  }
}
