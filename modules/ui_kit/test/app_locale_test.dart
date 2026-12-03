import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kit/ui_kit.dart';

void main() {
  group('AppLocale.fromLanguageCode', () {
    test('maps the supported language codes', () {
      expect(AppLocale.fromLanguageCode('ru'), AppLocale.ru);
      expect(AppLocale.fromLanguageCode('en'), AppLocale.en);
    });

    test('ignores the case of the code', () {
      expect(AppLocale.fromLanguageCode('EN'), AppLocale.en);
    });

    test('falls back to Russian for an unknown or missing code', () {
      expect(AppLocale.fromLanguageCode('de'), AppLocale.ru);
      expect(AppLocale.fromLanguageCode(null), AppLocale.ru);
    });
  });

  test('every locale has its own flag asset', () {
    final flags = AppLocale.values.map((locale) => locale.flag.path).toSet();
    expect(flags, hasLength(AppLocale.values.length));
  });
}
