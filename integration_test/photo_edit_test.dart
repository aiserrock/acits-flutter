import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localization/localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:patrol/patrol.dart';

import 'support/app_boot.dart';
import 'support/flows.dart';
import 'support/test_credentials.dart';

const _animal = String.fromEnvironment('ACITS_TEST_ANIMAL', defaultValue: 'Рекс');
const _wait = Duration(seconds: 40);

/// Нажимать ли «Готово» в редакторе (перекодирование фото). В CI выключено:
/// `--dart-define=ACITS_E2E_EXPORT_PHOTO=false`.
const _exportPhoto = bool.fromEnvironment('ACITS_E2E_EXPORT_PHOTO', defaultValue: true);

/// Сценарий 9 — редактирование уже загруженного фото.
///
/// Из карточки открываем галерею, жмём «Редактировать» на загруженном фото:
/// оригинал докачивается и открывается в редакторе. Применяем без изменений —
/// редактор закрывается, галерея остаётся с фото.
///
/// Нужен интернет: фото мок-набора лежат на внешнем хостинге картинок.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/photo_edit_test.dart`.
void main() {
  final creds = TestCredentials.fromEnv();

  patrolTest('an uploaded photo opens in the editor and comes back to the gallery', ($) async {
    await bootApp($, freshSession: true);
    final flows = Flows($);
    await flows.login(creds);
    await flows.openAnimalCard(_animal);

    // Галерея открывается нажатием на фото в шапке карточки.
    await $.tester.tap(find.byType(PageView).first);
    await $.pump();
    await $(LocaleKeys.galleryChoosePhotos.tr()).waitUntilVisible(timeout: _wait);

    // Кнопка правки есть только у фото, которое можно редактировать.
    final edit = find.byTooltip(LocaleKeys.commonEdit.tr());
    await $(edit).first.waitUntilVisible(timeout: _wait);
    await $(edit).first.tap();

    // Редактор открылся с докачанным оригиналом.
    await $(Icons.done).waitUntilVisible(timeout: _wait);

    if (_exportPhoto) {
      // «Готово»: фото перекодируется и возвращается в галерею.
      await $(Icons.done).first.tap();
    } else {
      // Закрыть без сохранения. На эмуляторе CI с программным рендерингом
      // перекодирование не укладывается даже в три минуты, поэтому там сценарий
      // проверяет открытие редактора, а сохранение — локальные прогоны и iOS.
      await $(Icons.clear).first.tap();
    }

    // Редактор закрылся, галерея снова на экране вместе с фото.
    await $(LocaleKeys.galleryChoosePhotos.tr()).waitUntilVisible(timeout: _wait);
    expect($(edit), findsWidgets);
  });
}
