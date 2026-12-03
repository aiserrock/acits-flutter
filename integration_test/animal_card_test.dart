import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localization/localization.dart';
import 'package:patrol/patrol.dart';

import 'support/app_boot.dart';
import 'support/flows.dart';
import 'support/test_credentials.dart';
import 'support/semantics_guard.dart';

/// Сценарий 5 — карточка животного открывается из списка.
///
/// Входим, переходим на вкладку «Животные», открываем первое животное мок-набора
/// и проверяем, что карточка построила шапку с именем и первую вкладку. Имя животного берётся из `--dart-define=ACITS_TEST_ANIMAL`; значение
/// по умолчанию — из набора Mockoon.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/animal_card_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
  final creds = TestCredentials.fromEnv();
  const animalName = String.fromEnvironment('ACITS_TEST_ANIMAL', defaultValue: 'Рекс');

  patrolTest('an animal card opens from the list with its header and first tab', ($) async {
    await bootApp($, freshSession: true);

    final flows = Flows($);
    await flows.login(creds);
    await flows.switchToAnimalsTab();
    await flows.waitTabLoaded();

    await $(animalName).tap();

    // Первая вкладка карточки. Заголовок экрана в развёрнутой шапке перекрыт фото,
    // поэтому ориентир — раздел «Основная информация».
    await $(LocaleKeys.animalCommonInfo.tr()).waitUntilVisible(timeout: const Duration(seconds: 40));
    // Имя стоит и поверх фото, и в схлопнутом заголовке.
    expect($(animalName), findsWidgets);
  });
}
