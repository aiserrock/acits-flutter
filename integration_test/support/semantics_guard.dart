import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stops the platform from switching Flutter semantics on or off while a
/// scenario runs.
///
/// Every scenario starts in a fresh app process (Android Test Orchestrator).
/// Patrol keeps accessibility services running during the session, so Android
/// may tell Flutter "semantics enabled" a moment after start. The binding then
/// opens its own `SemanticsHandle`. flutter_test records the number of handles
/// before the test body and checks it again at the end: a handle opened in
/// between fails a scenario that passed, with "A SemanticsHandle was active at
/// the end of the test". Patrol ignores these toggles too, but only from the
/// first line of the test body; this `setUp` closes the gap before it.
///
/// Call it first in a scenario file's `main`.
void ignorePlatformSemanticsToggles() {
  setUp(() {
    WidgetsBinding.instance.platformDispatcher.onSemanticsEnabledChanged = () {};
  });
}
