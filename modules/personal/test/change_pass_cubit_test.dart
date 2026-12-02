import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal/personal.dart';
import 'package:util/util.dart';

class MockPersonalRepository extends Mock implements PersonalRepository {}

void main() {
  late MockPersonalRepository repository;
  late ChangePassCubit cubit;

  setUp(() {
    repository = MockPersonalRepository();
    cubit = ChangePassCubit(repository);
  });

  tearDown(() => cubit.close());

  test('starts with an editable form', () {
    expect(cubit.state, isA<DataContent<void>>());
  });

  test('submit returns true and goes loading, then content', () async {
    when(() => repository.changePass('old', 'new')).thenAnswer((_) async => const Ok(null));
    final states = <DataState<void>>[];
    final sub = cubit.stream.listen(states.add);

    expect(await cubit.submit('old', 'new'), isTrue);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(states, [isA<DataLoading<void>>(), isA<DataContent<void>>()]);
    verify(() => repository.changePass('old', 'new')).called(1);
  });

  test('submit returns false and keeps the failure in the state', () async {
    when(() => repository.changePass(any(), any())).thenAnswer((_) async => const Err(NoInternet()));
    final states = <DataState<void>>[];
    final sub = cubit.stream.listen(states.add);

    expect(await cubit.submit('old', 'new'), isFalse);
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(states, [isA<DataLoading<void>>(), isA<DataError<void>>()]);
    expect((cubit.state as DataError<void>).error, isA<NoInternet>());
  });

  test('a late answer after close does not throw', () async {
    when(() => repository.changePass(any(), any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return const Ok(null);
    });

    final pending = cubit.submit('old', 'new');
    await cubit.close();

    expect(await pending, isTrue);
  });
}
