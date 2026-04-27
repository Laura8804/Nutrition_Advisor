class FoodItem {
  final String name;
  final double calories;
  final double carbohydrates;
  final double protein;
  final double fat;

  const FoodItem({
    required this.name,
    required this.calories,
    required this.carbohydrates,
    required this.protein,
    required this.fat,
  });

  factory FoodItem.fromMap(Map<String, dynamic> map) {
    return FoodItem(
      name: (map['name'] as String).toLowerCase().trim(),
      calories: (map['calories'] as num).toDouble(),
      carbohydrates: (map['carbohydrates'] as num).toDouble(),
      protein: (map['protein'] as num).toDouble(),
      fat: (map['fat'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'calories': calories,
      'carbohydrates': carbohydrates,
      'protein': protein,
      'fat': fat,
    };
  }
}
