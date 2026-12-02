import 'package:auth/auth.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockConfig extends Mock implements AuthConfigInitializer {}

List<OnboardingData> _pages(int count) => [
  for (var i = 0; i < count; i++) OnboardingData(image: const SizedBox(), title: 'title $i', message: 'message $i'),
];

void main() {
  late MockConfig config;

  setUp(() => config = MockConfig());

  OnboardingBloc build([int pages = 3]) => OnboardingBloc(configService: config, onboardingData: _pages(pages));

  test('starts on the first page', () async {
    final bloc = build();

    expect(bloc.state, const OnboardingState(currentViewPage: 0, isLast: false));
    await bloc.close();
  });

  test('next walks the pages, marks the last one and then asks to close', () async {
    final bloc = build();
    final states = <OnboardingState>[];
    final sub = bloc.stream.listen(states.add);

    bloc
      ..add(OnboardingEventOnNext())
      ..add(OnboardingEventOnNext())
      ..add(OnboardingEventOnNext());
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(states, [
      const OnboardingState(currentViewPage: 1, isLast: false),
      const OnboardingState(currentViewPage: 2, isLast: true),
      isA<OnboardingStateNeedCloseRoute>(),
    ]);
    await bloc.close();
  });

  test('swiping to a page sets the position and the last-page flag', () async {
    final bloc = build();
    final states = <OnboardingState>[];
    final sub = bloc.stream.listen(states.add);

    bloc
      ..add(const OnboardingEventOnPosition(2))
      ..add(const OnboardingEventOnPosition(0));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(states, [
      const OnboardingState(currentViewPage: 2, isLast: true),
      const OnboardingState(currentViewPage: 0, isLast: false),
    ]);
    await bloc.close();
  });

  test('closing marks the first launch as done', () async {
    final bloc = build();

    verifyNever(() => config.setFirstLaunch());
    await bloc.close();

    verify(() => config.setFirstLaunch()).called(1);
  });
}
