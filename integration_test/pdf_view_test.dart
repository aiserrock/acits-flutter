import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localization/localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patrol/patrol.dart';

import 'support/app_boot.dart';
import 'support/flows.dart';
import 'support/test_credentials.dart';
import 'support/semantics_guard.dart';

const _animal = String.fromEnvironment('ACITS_TEST_ANIMAL', defaultValue: 'Рекс');
const _wait = Duration(seconds: 40);

/// Сценарий 10 — просмотр PDF-карточки животного.
///
/// Из карточки животного жмём «Поделиться»: открывается просмотр документа,
/// PDF загружается и отрисовывается, панель с действиями активна.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/pdf_view_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
  final creds = TestCredentials.fromEnv();

  patrolTest('the animal card PDF is fetched and rendered in the document viewer', ($) async {
    await bootApp($, freshSession: true);
    final flows = Flows($);
    await flows.login(creds);
    await flows.openAnimalCard(_animal);

    await $(Icons.share_outlined).tap();

    // Документ загружен: просмотрщик показывает действия, заглушки ошибки нет.
    await $(find.byTooltip(LocaleKeys.docViewerDownload.tr())).waitUntilVisible(timeout: _wait);
    expect($(find.byTooltip(LocaleKeys.docViewerRotate.tr())), findsWidgets);
    expect($(LocaleKeys.commonReloadBtn.tr()), findsNothing);
  });
}
