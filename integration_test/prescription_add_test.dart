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

/// Сценарий 7 — добавление назначения: пикеры даты, времени и дозировки.
///
/// Из карточки животного открываем форму назначения, выбираем дату и время
/// системными диалогами, препарат — поиском, дозировку — в шторке, и сохраняем.
/// После сохранения форма закрывается и карточка снова на вкладке назначений.
///
/// Запуск: `tool/ci/e2e_mock.sh --target integration_test/prescription_add_test.dart`.
void main() {
  ignorePlatformSemanticsToggles();
  final creds = TestCredentials.fromEnv();

  patrolTest('a prescription is added from the animal card through the date, time and dosage pickers', ($) async {
    await bootApp($, freshSession: true);
    final flows = Flows($);
    await flows.login(creds);
    await flows.openAnimalCard(_animal);

    await flows.openAnimalCardTab(AnimalDetailTestKeys.prescriptions);
    await $(LocaleKeys.animalPrescriptions.tr()).waitUntilVisible(timeout: _wait);
    await $(FloatingActionButton).tap();
    await $(LocaleKeys.prescriptionTitleAdd.tr()).waitUntilVisible(timeout: _wait);

    // Дата: строка открывает системный календарь; подтверждаем предложенный день.
    await flows.tapFormRow(Icons.calendar_today_outlined);
    await $(DatePickerDialog).waitUntilVisible();
    await $(MaterialLocalizations.of($.tester.element(find.byType(DatePickerDialog))).okButtonLabel).tap();
    // У выбранного значения появляется кнопка удаления (она под той же накладкой строки).
    await $(Icons.remove_circle_outline_rounded).waitUntilExists();
    expect($(Icons.remove_circle_outline_rounded), findsOneWidget);

    // Время: системный диалог, подтверждаем текущее.
    await flows.tapFormRow(Icons.watch_later_outlined);
    await $(TimePickerDialog).waitUntilVisible();
    await $(MaterialLocalizations.of($.tester.element(find.byType(TimePickerDialog))).okButtonLabel).tap();
    expect($(Icons.remove_circle_outline_rounded), findsNWidgets(2));

    // Препарат из аптеки приюта, затем дозировка в шторке.
    await flows.tapFormRow(Icons.menu_open_rounded);
    await $(ListTile).first.waitUntilVisible(timeout: _wait);
    await $(ListTile).first.tap();
    await $(TextField).last.enterText('2');
    await $(LocaleKeys.commonAccept.tr()).tap();
    await $.pumpAndSettle();
    expect($(Icons.remove_circle_outline_rounded), findsNWidgets(3));

    // Сохранение: форма закрывается, карточка на вкладке назначений.
    await $(Icons.done_all).tap();
    await $(LocaleKeys.animalPrescriptions.tr()).waitUntilVisible(timeout: _wait);
    await $.pumpAndSettle();
    expect($(LocaleKeys.prescriptionTitleAdd.tr()), findsNothing);
  });
}
