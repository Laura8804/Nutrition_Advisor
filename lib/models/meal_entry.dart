import 'package:cloud_firestore/cloud_firestore.dart';

class MealEntry {
  final String food;
  final double grams;
  final double calories;
  final DateTime timestamp;
  final double quantity;
  final String unit;
  final String source;

  const MealEntry({
    required this.food,
    required this.grams,
    required this.calories,
    required this.timestamp,
    required this.quantity,
    required this.unit,
    required this.source,
  });

  Map<String, dynamic> toMap() {
    return {
      'food': food,
      'grams': grams,
      'calories': calories,
      'timestamp': Timestamp.fromDate(timestamp),
      'quantity': quantity,
      'unit': unit,
      'source': source,
    };
  }

  factory MealEntry.fromMap(Map<String, dynamic> map) {
    final timestampValue = map['timestamp'];
    return MealEntry(
      food: (map['food'] as String? ?? '').trim(),
      grams: (map['grams'] as num?)?.toDouble() ?? 0,
      calories: (map['calories'] as num?)?.toDouble() ?? 0,
      timestamp: timestampValue is Timestamp
          ? timestampValue.toDate()
          : DateTime.tryParse(timestampValue?.toString() ?? '') ??
                DateTime.now(),
      quantity: (map['quantity'] as num?)?.toDouble() ?? 1,
      unit: (map['unit'] as String? ?? 'serving').trim(),
      source: (map['source'] as String? ?? 'unknown').trim(),
    );
  }
}
