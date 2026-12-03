import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localization/localization.dart';
import 'package:patrol/patrol.dart';

import 'support/app_boot.dart';
import 'support/flows.dart';
import 'support/semantics_guard.dart';

/// Сценарий 6 — экран регистрации открывается и переключает формы.
///
/// С экрана входа переходим к регистрации, проверяем форму организации, затем
/// переключаемся на вкладку пользователя и проверяем её поля. Сеть не нужна:
/// запросы уходят только при отправке формы и выборе приюта.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/registration_screen_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
  patrolTest('registration opens from login and switches between its two forms', ($) async {
    await bootApp($, freshSession: true);
    await Flows($).waitForLoginScreen();

    await $(LocaleKeys.loginToRegistration.tr()).tap();

    // Ориентиры — обычный текст форм. Подписи полей ввода не годятся: Patrol ищет
    // только то, по чему можно нажать, а нажатие на подпись получает само поле.
    // Скрытая форма остаётся в дереве (AnimatedCrossFade), но нажатий не принимает.

    // Форма организации — вкладка по умолчанию: пояснение про администратора есть только на ней.
    await $(LocaleKeys.regAdminRegMsg.tr()).waitUntilVisible();

    // Вкладка пользователя: пояснение уходит, появляется выбор роли.
    await $(LocaleKeys.regUser.tr()).tap();
    await $(LocaleKeys.regUserRole.tr()).waitUntilVisible();
    expect($(LocaleKeys.regAdminRegMsg.tr()).hitTestable(), findsNothing);
  });
}
