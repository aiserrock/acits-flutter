import 'package:animals/animals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart' show AppTheme;

void main() {
  test('«in the shelter» is marked with the brand colour itself, not a near copy of it', () {
    expect(AnimalStatus.inTheShelter.dotColor, AppTheme.brand);
  });

  test('every status has a colour', () {
    for (final status in AnimalStatus.values) {
      expect(status.dotColor.a, 1.0, reason: '$status');
    }
  });
}
