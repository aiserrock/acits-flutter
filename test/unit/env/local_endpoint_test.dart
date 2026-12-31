import 'package:acits_flutter/observability_setup.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ui_kit/ui_kit.dart';

import '../../dev/di/di_container.dart';
import '../../dev/env/local_endpoint.dart';
import '../../dev/service/shared_pref/debug_preference_storage.dart';
import '../../dev/ui/debug_screen/debug_screen.dart';

void main() {
  test('the local address is built from a bare host', () {
    expect(localApiUrl(localDefaultHost), 'http://localhost:8000');
    expect(localApiUrl('192.168.1.10'), 'http://192.168.1.10:8000');
  });

  test('a scheme, a port, a path or an empty value is not a host', () {
    for (final host in ['', 'http://localhost', 'localhost:8000', 'localhost/api', 'my host']) {
      expect(isValidLocalHost(host), isFalse, reason: host);
    }
    expect(isValidLocalHost('mac.local'), isTrue);
  });

  group('debug screen', () {
    Future<void> open(WidgetTester tester, Map<String, String> saved) async {
      SharedPreferences.setMockInitialValues({});
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (call) async => null,
      );
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(1000, 3000);
      addTearDown(tester.view.reset);
      addTearDown(getIt.reset);
      await tester.runAsync(() => initDevDi(ObservabilitySetup(environment: 'dev')));
      // The app keeps one SharedPreferences instance per process, so the values
      // go through it: new mock values would not reach the second test.
      final prefs = getIt<SharedPreferences>();
      for (final key in ['baseUrl', 'localHost']) {
        final value = saved[key];
        await (value == null ? prefs.remove(key) : prefs.setString(key, value));
      }
      await tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: const DebugScreen()));
    }

    testWidgets('Local asks for a host and rejects a full URL', (tester) async {
      await open(tester, {});
      expect(find.byKey(const Key('debug_local_host')), findsNothing);

      await tester.tap(find.text('Local (acits-backend)'));
      await tester.pump();
      await tester.enterText(find.byKey(const Key('debug_local_host')), 'http://localhost');
      await tester.tap(find.text('Применить'));
      await tester.pump();

      expect(find.textContaining('без схемы и порта'), findsOneWidget);
      expect(getIt<DebugPreferenceStorage>().baseUrl, isNull);
    });

    testWidgets('a saved local host is selected again', (tester) async {
      await open(tester, {'baseUrl': 'http://192.168.1.10:8000', 'localHost': '192.168.1.10'});
      final field = tester.widget<TextField>(find.byKey(const Key('debug_local_host')));
      expect(field.controller?.text, '192.168.1.10');
    });
  });
}
