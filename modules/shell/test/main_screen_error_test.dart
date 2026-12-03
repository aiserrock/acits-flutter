import 'package:app_services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prescriptions/prescriptions.dart' show PrescriptionExecutionToday, PrescriptionRepository;
import 'package:shell/presentation/main/main_screen.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:util/util.dart';

class _MockRepository extends Mock implements PrescriptionRepository {}

/// The «Today» tab when its list cannot be loaded: the tab used to stay blank.
void main() {
  late _MockRepository repository;

  void stubToday(Result<Failure, List<PrescriptionExecutionToday>> result) {
    when(
      () => repository.listTodayExecutions(
        search: any(named: 'search'),
        ordering: any(named: 'ordering'),
      ),
    ).thenAnswer((_) async => result);
  }

  setUp(() => repository = _MockRepository());

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: MainScreen(repository: repository, debugService: DebugService()),
    ),
  );

  testWidgets('a failed load shows the error with a retry button', (tester) async {
    stubToday(const Err(NoInternet()));

    await pump(tester);
    await tester.pump();

    expect(find.byType(ErrorStubWidget), findsOneWidget);
  });

  testWidgets('retry asks for the list again and shows it', (tester) async {
    stubToday(const Err(ServerFailure(503)));
    await pump(tester);
    await tester.pump();

    stubToday(const Ok(<PrescriptionExecutionToday>[]));
    await tester.tap(find.byType(PrimaryButton));
    await tester.pump();
    await tester.pump();

    expect(find.byType(ErrorStubWidget), findsNothing);
    verify(
      () => repository.listTodayExecutions(
        search: any(named: 'search'),
        ordering: any(named: 'ordering'),
      ),
    ).called(2);
  });
}
