import 'package:flutter_test/flutter_test.dart';
import 'package:nutrition_advisor/services/portion_converter.dart';

void main() {
  final converter = PortionConverter();

  test('Converts mapped food portions correctly', () {
    expect(converter.convertToGrams('chapati', 2, 'pieces'), 200);
    expect(converter.convertToGrams('beans', 1, 'cup'), 150);
    expect(converter.convertToGrams('soda', 1, 'bottle'), 330);
  });

  test('Falls back to unit defaults for unknown foods', () {
    expect(converter.convertToGrams('mystery meal', 2, 'cups'), 480);
    expect(converter.convertToGrams('mystery meal', 1, 'serving'), 100);
  });
}
