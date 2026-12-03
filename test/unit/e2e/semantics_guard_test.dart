import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../integration_test/support/semantics_guard.dart';

/// The guard the Patrol scenarios use: a platform "semantics enabled" message
/// that arrives after the test started must not open a semantics handle,
/// otherwise flutter_test fails the test at its end.
void main() {
  ignorePlatformSemanticsToggles();

  testWidgets('a platform semantics toggle during the test opens no handle', (tester) async {
    final before = SemanticsBinding.instance.debugOutstandingSemanticsHandles;

    // What Android does when an accessibility service comes up.
    tester.platformDispatcher.semanticsEnabledTestValue = true;
    await tester.pump();

    expect(SemanticsBinding.instance.debugOutstandingSemanticsHandles, before);
    tester.platformDispatcher.clearSemanticsEnabledTestValue();
  });
}
