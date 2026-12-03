import 'package:app_services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:navigation/navigation.dart';

class _RecordingNavigator implements AppNavigator {
  final went = <String>[];
  final pushed = <String>[];

  @override
  void go(String location) => went.add(location);

  @override
  void push(String location) => pushed.add(location);
}

void main() {
  // The service subscribes to the platform link stream in its constructor.
  TestWidgetsFlutterBinding.ensureInitialized();

  late _RecordingNavigator navigator;
  late DeepLinkService service;

  setUp(() {
    // No native side in tests: the platform channel answers MissingPluginException.
    navigator = _RecordingNavigator();
    service = DeepLinkService(navigator);
  });

  tearDown(() => service.onDispose());

  test('a plugin that does not answer does not surface as an unhandled error', () async {
    // Let the failed getInitialLink future settle; an unhandled error would fail the test.
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(service.getResetInitLink(), isNull);
  });

  test('an e-mail verification link opens the confirmation screen with the link encoded', () {
    const link = 'https://app.acits.ru/api/v1/users/verify-email/?token=abc&x=1';

    service.onLinkHandle(link);

    expect(navigator.pushed, ['${Routes.emailConfirmation}?link=${Uri.encodeComponent(link)}']);
    expect(navigator.went, isEmpty);
  });

  test('a password reset link opens the reset screen', () {
    const link = 'https://app.acits.ru/api/v1/users/reset-password/confirm/MTIz/abc-def/';

    service.onLinkHandle(link);

    expect(navigator.pushed, ['${Routes.resetPassword}?link=${Uri.encodeComponent(link)}']);
  });

  test('a foreign or unrelated link does not navigate', () {
    service
      ..onLinkHandle('https://evil.test/?x=api/v1/users/verify-email')
      ..onLinkHandle('https://app.acits.ru/animals/42')
      ..onLinkHandle('not a link');

    expect(navigator.pushed, isEmpty);
    expect(navigator.went, isEmpty);
  });
}
