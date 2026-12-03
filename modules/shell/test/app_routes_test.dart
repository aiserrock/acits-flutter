import 'package:flutter_test/flutter_test.dart';
import 'package:shell/navigation/app_router.dart';

void main() {
  group('AppRoutes.legacyAnimalRedirect', () {
    test('a numeric id goes to the animal page', () {
      expect(AppRoutes.legacyAnimalRedirect({'id': '42'}), AppRoutes.animalDetailPath(42));
    });

    test('a mangled or missing id falls back to the animal list', () {
      expect(AppRoutes.legacyAnimalRedirect({'id': 'abc'}), AppRoutes.animals);
      expect(AppRoutes.legacyAnimalRedirect(const {}), AppRoutes.animals);
    });
  });
}
