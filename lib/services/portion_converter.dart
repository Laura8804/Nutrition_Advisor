class PortionConverter {
  static const Map<String, double> _portionMap = {
    'chapati': 100,
    'banana': 118,
    'bananas': 118,
    'avocado': 150,
    'avocados': 150,
    'egg': 50,
    'eggs': 50,
    'beans_cup': 150,
    'rice_cup': 158,
    'posho_cup': 170,
    'porridge_cup': 240,
    'milk_cup': 240,
    'soda_bottle': 330,
    'water_bottle': 500,
  };

  static const Map<String, double> _unitDefaults = {
    'piece': 100,
    'pieces': 100,
    'cup': 240,
    'cups': 240,
    'bottle': 330,
    'bottles': 330,
    'plate': 350,
    'plates': 350,
    'serving': 100,
    'servings': 100,
    'gram': 1,
    'grams': 1,
    'g': 1,
    'kilogram': 1000,
    'kilograms': 1000,
    'kg': 1000,
    'ml': 1,
    'liter': 1000,
    'liters': 1000,
  };

  double convertToGrams(String food, double quantity, String unit) {
    final normalizedFood = _normalize(food);
    final normalizedUnit = _normalize(unit);
    final exactKey = '${normalizedFood}_$normalizedUnit';

    final gramsPerUnit =
        _portionMap[exactKey] ??
        _portionMap[normalizedFood] ??
        _unitDefaults[normalizedUnit] ??
        100;

    return _round(quantity * gramsPerUnit);
  }

  String _normalize(String value) {
    return value.toLowerCase().trim().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  }

  double _round(double value) => double.parse(value.toStringAsFixed(2));
}
