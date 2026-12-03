import 'package:acits_flutter/di/di_container.dart';
import 'package:acits_flutter/observability_setup.dart';
import 'package:app_services/app_services.dart';
import 'package:di/di.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:navigation/navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Builds the real production container. The generated registration code is
/// not covered by any other test, and a constructor dependency that is
/// registered too late only shows up when the app starts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Secure storage has no native side in tests: answer every call with null.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
      (call) async => null,
    );
  });

  tearDown(getIt.reset);

  test('the production container builds and resolves its eager services', () async {
    await initDi(ObservabilitySetup(environment: 'prod'));

    expect(getIt<AuthService>(), isNotNull);
    expect(getIt<DeepLinkService>(), isNotNull);
    expect(getIt<PreferenceStorage>().currentShelterId, isNull);
    expect(getIt<GoRouter>(), isNotNull);
  });

  test('logout reaches the router through the navigator attached after DI', () async {
    await initDi(ObservabilitySetup(environment: 'prod'));
    final router = getIt<GoRouter>();

    getIt<AuthService>().logout();
    await Future<void>.delayed(Duration.zero);

    expect(router.routeInformationProvider.value.uri.path, Routes.login);
  });

  test('an incoming password reset link is pushed through the same navigator', () async {
    await initDi(ObservabilitySetup(environment: 'prod'));

    expect(() => getIt<AppNavigator>().push('${Routes.resetPassword}?link=x'), returnsNormally);
  });
}
