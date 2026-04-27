import 'package:cloud_firestore/cloud_firestore.dart';

class MealLog {
  final String id;
  final String userId;
  final String dateKey;
  final String rawInput;
  final List<String> foods;
  final double calories;
  final double carbohydrates;
  final double protein;
  final double fat;
  final DateTime createdAt;

  const MealLog({
    required this.id,
    required this.userId,
    required this.dateKey,
    required this.rawInput,
    required this.foods,
    required this.calories,
    required this.carbohydrates,
    required this.protein,
    required this.fat,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'dateKey': dateKey,
      'rawInput': rawInput,
      'foods': foods,
      'calories': calories,
      'carbohydrates': carbohydrates,
      'protein': protein,
      'fat': fat,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  factory MealLog.fromMap(Map<String, dynamic> map) {
    final createdAtValue = map['createdAt'];

    return MealLog(
      id: map['id'] as String,
      userId: map['userId'] as String,
      dateKey: map['dateKey'] as String,
      rawInput: map['rawInput'] as String,
      foods: List<String>.from(map['foods'] ?? const []),
      calories: (map['calories'] as num).toDouble(),
      carbohydrates: (map['carbohydrates'] as num).toDouble(),
      protein: (map['protein'] as num).toDouble(),
      fat: (map['fat'] as num).toDouble(),
      createdAt: createdAtValue is Timestamp
          ? createdAtValue.toDate()
          : DateTime.parse(createdAtValue as String),
    );
  }
}
