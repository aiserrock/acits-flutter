import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal/personal.dart' show PersonalRepository, UserProfile;
import 'package:shell/widget/cubit/personal_drawer_cubit.dart';
import 'package:util/util.dart';

class MockPersonalRepository extends Mock implements PersonalRepository {}

UserProfile _profile() => UserProfile(
  id: 1,
  username: 'grace',
  firstName: 'Grace',
  lastName: 'Hopper',
  fullName: 'Grace Hopper',
  email: 'g@n.mil',
  dateJoined: DateTime.utc(2020),
  isVerified: true,
);

void main() {
  late MockPersonalRepository repository;

  setUp(() => repository = MockPersonalRepository());

  test('loads the profile on creation', () async {
    when(() => repository.fetchPersonal(force: any(named: 'force'))).thenAnswer((_) async => Ok(_profile()));

    final cubit = PersonalDrawerCubit(repository);
    expect(cubit.state, isA<DataLoading<UserProfile>>());
    await cubit.stream.firstWhere((state) => state is! DataLoading<UserProfile>);

    expect(cubit.state.valueOrNull?.fullName, 'Grace Hopper');
    verify(() => repository.fetchPersonal(force: any(named: 'force'))).called(1);
    await cubit.close();
  });

  test('a failed load keeps the Failure for the drawer to show', () async {
    when(() => repository.fetchPersonal(force: any(named: 'force'))).thenAnswer((_) async => const Err(NoInternet()));

    final cubit = PersonalDrawerCubit(repository);
    await cubit.stream.firstWhere((state) => state is! DataLoading<UserProfile>);

    expect((cubit.state as DataError<UserProfile>).error, isA<NoInternet>());
    await cubit.close();
  });

  test('closing before the answer arrives does not throw', () async {
    when(() => repository.fetchPersonal(force: any(named: 'force'))).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      return Ok(_profile());
    });

    final cubit = PersonalDrawerCubit(repository);
    await cubit.close();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(cubit.isClosed, isTrue);
  });
}
