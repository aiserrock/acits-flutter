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

/// Сценарий 9 — редактирование уже загруженного фото.
///
/// Из карточки открываем галерею, жмём «Редактировать» на загруженном фото:
/// оригинал докачивается и открывается в редакторе. Поворачиваем фото и жмём
/// «Готово»: редактор закрывается, а галерея остаётся на экране с исправленным
/// фото. До исправления «Готово» закрывало и галерею, и правка пропадала.
///
/// Фото отдаёт сам мок (`/media/mock/...`), интернет не нужен.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/photo_edit_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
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

    // Правка: поворот в редакторе обрезки, применить, затем «Готово».
    await $(Icons.crop_rotate_rounded).tap();
    await $(Icons.rotate_90_degrees_ccw_outlined).waitUntilVisible(timeout: _wait);
    await $(Icons.rotate_90_degrees_ccw_outlined).tap();
    // Две кнопки «Готово» — у редактора обрезки и у главного редактора; у обеих
    // подсказка «Done». Видимая и доступная для нажатия — та, что сверху.
    await $(find.byTooltip('Done')).hitTestable().tap();
    await $(Icons.crop_rotate_rounded).waitUntilVisible(timeout: _wait);
    await $(find.byTooltip('Done')).hitTestable().tap();

    // Редактор закрылся, галерея снова на экране вместе с фото.
    await $(LocaleKeys.galleryChoosePhotos.tr()).waitUntilVisible(timeout: _wait);
    expect($(edit), findsWidgets);
  });
}
