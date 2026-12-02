import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prescriptions/prescriptions.dart';

class MockPrescriptionRepository extends Mock implements PrescriptionRepository {}

class MockRouter extends Mock implements PrescriptionsRouterService {}

class MockAnimalLoader extends Mock implements PrescriptionAnimalLoader {}

class MockTypeLabels extends Mock implements PrescriptionTypeLabels {}

void main() {
  late MockPrescriptionRepository repository;
  late MockRouter router;
  late MockAnimalLoader animalLoader;
  late MockTypeLabels typeLabels;
  final messengerKey = GlobalKey<ScaffoldMessengerState>();

  PrescriptionEditCubit build({PrescriptionAnimalRef? initAnimal, int? initAnimalId}) => PrescriptionEditCubit(
    repository,
    router,
    animalLoader,
    typeLabels,
    messengerKey,
    initAnimal: initAnimal,
    initAnimalId: initAnimalId,
  );

  setUp(() {
    repository = MockPrescriptionRepository();
    router = MockRouter();
    animalLoader = MockAnimalLoader();
    typeLabels = MockTypeLabels();
    when(() => typeLabels.nameForWire(any())).thenReturn('Тип');
  });

  test('preset animal is loaded via the animal-loader port on creation', () async {
    when(
      () => animalLoader.loadById(777),
    ).thenAnswer((_) async => const PrescriptionAnimalRef(id: 777, name: 'Барсик'));

    final cubit = build(initAnimalId: 777);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.animal?.id, 777);
    expect(cubit.state.animal?.name, 'Барсик');
    verify(() => animalLoader.loadById(777)).called(1);
  });

  test('getTabs maps types through the type-labels port', () {
    when(() => typeLabels.nameForWire('COURSE_OF_TREATMENT')).thenReturn('Курс лечения');

    final cubit = build();

    expect(cubit.getTabs(), isNotEmpty);
    expect(cubit.getTabs().first, 'Курс лечения');
  });

  test('onAnimalPressed stores the ref picked via the router port (create mode)', () async {
    when(() => router.pickAnimal()).thenAnswer((_) async => const PrescriptionAnimalRef(id: 9, name: 'Рекс'));

    final cubit = build();
    cubit.onAnimalPressed();
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.animal?.id, 9);
    verify(() => router.pickAnimal()).called(1);
  });

  group('pickers', () {
    const drug = Drug(id: 3, name: 'Амоксициллин', formOfDrug: 2, formOfDrugName: 'таблетки');

    test('pickDrug returns what the router port picked', () async {
      when(() => router.pickDrug()).thenAnswer((_) async => drug);

      expect(await build().pickDrug(), same(drug));
      verify(() => router.pickDrug()).called(1);
    });

    test('addDrug appends the drug with its dosage', () {
      final cubit = build();

      cubit.addDrug(drug, 1.5);

      final added = cubit.state.drugs.single;
      expect(added.drugId, 3);
      expect(added.drugDosage, 1.5);
      expect(added.drugName, 'Амоксициллин');
      expect(added.formOfDrug, 'таблетки');
    });

    test('addStartDate keeps the dates sorted', () {
      final cubit = build();

      cubit.addStartDate(DateTime(2026, 12, 10));
      cubit.addStartDate(DateTime(2026, 12, 5));

      expect(cubit.state.daysList, [DateTime(2026, 12, 5), DateTime(2026, 12, 10)]);
    });

    test('addAtTime keeps the times sorted', () {
      final cubit = build();

      cubit.addAtTime(const TimeOfDay(hour: 18, minute: 0));
      cubit.addAtTime(const TimeOfDay(hour: 9, minute: 30));

      expect(cubit.state.atTimeList, const [TimeOfDay(hour: 9, minute: 30), TimeOfDay(hour: 18, minute: 0)]);
    });

    test('startDateBounds starts from today when no date is picked', () {
      final bounds = build().startDateBounds();
      final now = DateTime.now();

      expect(bounds.initial.difference(now).inMinutes.abs(), lessThan(1));
      expect(bounds.initial.difference(bounds.first).inDays, 30);
      expect(bounds.last.difference(bounds.initial).inDays, 120);
    });

    test('startDateBounds proposes the day after the last picked date', () {
      final cubit = build();
      cubit.addStartDate(DateTime(2026, 12, 5));
      cubit.addStartDate(DateTime(2026, 12, 10));

      expect(cubit.startDateBounds().initial, DateTime(2026, 12, 11));
    });
  });
}
