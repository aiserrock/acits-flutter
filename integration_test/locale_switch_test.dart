import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patrol/patrol.dart';
import 'package:ui_kit/ui_kit.dart' show AppLocale, LocaleSwitcher;

import 'support/app_boot.dart';
import 'support/flows.dart';
import 'support/test_credentials.dart';
import 'support/semantics_guard.dart';

/// Сценарий 11 — переключатель языка на экране входа и в боковом меню.
///
/// Ожидаемые тексты берутся из файлов переводов, а не из `tr()`: так сценарий
/// проверяет, что после нажатия на флаг экран действительно перерисован на
/// другом языке, включая `const`-виджеты. В конце язык возвращается к исходному:
/// выбор сохраняется на устройстве и влиял бы на следующие сценарии.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/locale_switch_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
  final creds = TestCredentials.fromEnv();

  patrolTest('the language switcher redraws the login screen and the drawer in the chosen language', ($) async {
    final strings = <AppLocale, Map<String, dynamic>>{
      for (final locale in AppLocale.values)
        locale:
            jsonDecode(await rootBundle.loadString('assets/translations/${locale.name}.json')) as Map<String, dynamic>,
    };
    String text(AppLocale locale, String key) => strings[locale]![key] as String;
    AppLocale shown() =>
        AppLocale.fromLanguageCode($.tester.element(find.byType(LocaleSwitcher).first).locale.languageCode);
    Future<void> switchTo(AppLocale locale) async {
      await $(LocaleSwitcher.keyFor(locale)).tap();
      await $.pumpAndSettle();
    }

    await bootApp($, freshSession: true);
    final flows = Flows($);
    await flows.waitForLoginScreen();
    final initial = shown();
    final other = AppLocale.values.firstWhere((l) => l != initial);

    // Экран входа: кнопка входа (заглавными), ссылка на регистрацию, «забыли пароль».
    await switchTo(other);
    for (final locale in [other, initial]) {
      final present = locale == other ? findsOneWidget : findsNothing;
      expect(find.text(text(locale, 'loginEntryBtn').toUpperCase()), present, reason: 'sign-in button, ${locale.name}');
      expect(find.text(text(locale, 'loginToRegistration')), present, reason: 'registration link, ${locale.name}');
      expect(find.text(text(locale, 'loginForgetPass')), present, reason: 'forgot password, ${locale.name}');
    }
    await switchTo(initial);
    expect(find.text(text(initial, 'loginEntryBtn').toUpperCase()), findsOneWidget);

    // Боковое меню: его пункты и подписи нижней панели под ним.
    await flows.login(creds);
    await $(Icons.menu).tap();
    await $(text(initial, 'personLogout')).waitUntilVisible();
    await switchTo(other);
    for (final locale in [other, initial]) {
      final present = locale == other ? findsWidgets : findsNothing;
      expect(find.text(text(locale, 'personLogout')), present, reason: 'drawer item, ${locale.name}');
      expect(find.text(text(locale, 'personChangePass')), present, reason: 'drawer item, ${locale.name}');
      expect(find.text(text(locale, 'commonToday')), present, reason: 'tab label under the drawer, ${locale.name}');
      expect(find.text(text(locale, 'commonAnimals')), present, reason: 'tab label under the drawer, ${locale.name}');
    }
    await switchTo(initial);
    expect(find.text(text(initial, 'personLogout')), findsWidgets);
  });
}
