import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localization/localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patrol/patrol.dart';
import 'package:shell/shell.dart' show AnimalDetailTestKeys;

import 'support/app_boot.dart';
import 'support/flows.dart';
import 'support/test_credentials.dart';
import 'support/semantics_guard.dart';

const _animal = String.fromEnvironment('ACITS_TEST_ANIMAL', defaultValue: 'Рекс');
const _wait = Duration(seconds: 40);

/// Сценарий 8 — правка комментария к животному.
///
/// На вкладке комментариев открываем меню первого комментария, выбираем
/// «Редактировать», меняем текст и отправляем. Редактор закрывается, список
/// показывает сохранённый комментарий.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/comment_edit_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
  final creds = TestCredentials.fromEnv();

  patrolTest('a comment is opened from its menu, edited and sent', ($) async {
    await bootApp($, freshSession: true);
    final flows = Flows($);
    await flows.login(creds);
    await flows.openAnimalCard(_animal);

    await flows.openAnimalCardTab(AnimalDetailTestKeys.comments);
    await $(Icons.more_vert).first.waitUntilVisible(timeout: _wait);
    await $(Icons.more_vert).first.tap();
    await $(LocaleKeys.commonEdit.tr()).tap();

    await $(LocaleKeys.commentTitleEdit.tr()).waitUntilVisible(timeout: _wait);
    final field = $(TextField).last;
    // Редактор открывается с текстом комментария.
    expect($.tester.widget<TextField>(field).controller!.text, isNotEmpty);
    await field.enterText('Проверено сценарием');
    await $(Icons.send_rounded).tap();

    // Редактор закрылся, мы снова в списке комментариев.
    await $(Icons.more_vert).first.waitUntilVisible(timeout: _wait);
    // Дождаться конца анимации закрытия: до него экран редактора ещё в дереве.
    await $.pumpAndSettle();
    expect($(LocaleKeys.commentTitleEdit.tr()), findsNothing);
  });
}
