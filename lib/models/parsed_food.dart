class ParsedFood {
  final String food;
  final double quantity;
  final String unit;

  const ParsedFood({
    required this.food,
    required this.quantity,
    required this.unit,
  });

  factory ParsedFood.fromMap(Map<String, dynamic> map) {
    final quantityValue = map['quantity'];
    return ParsedFood(
      food: (map['food'] as String? ?? '').toLowerCase().trim(),
      quantity: quantityValue is num
          ? quantityValue.toDouble()
          : double.tryParse(quantityValue?.toString() ?? '') ?? 1,
      unit: (map['unit'] as String? ?? 'serving').toLowerCase().trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'food': food, 'quantity': quantity, 'unit': unit};
  }
}
