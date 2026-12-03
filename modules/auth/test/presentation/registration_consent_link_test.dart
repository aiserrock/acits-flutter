import 'package:auth/auth.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart' show AppTheme;

class _MockAuth extends Mock implements AuthSessionApi {}

class _MockRouter extends Mock implements AuthRouterService {}

/// The link span of the personal-data consent line (the one with a recognizer).
TextSpan _linkSpan(WidgetTester tester) {
  final rich = tester.widget<RichText>(
    find.descendant(of: find.byType(RegistrationPersonalData), matching: find.byType(RichText)).last,
  );
  TextSpan? link;
  rich.text.visitChildren((span) {
    if (span is TextSpan && span.recognizer != null) link = span;
    return true;
  });
  return link!;
}

/// The scope only needs form controllers to exist; the consent line reads the
/// icons from it. A real [TabController] needs a ticker, hence the host State.
class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);
  late final _forms = RegistrationFormControllers(tabController: _tabs);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RegistrationScope(
      forms: _forms,
      router: _MockRouter(),
      checkOnIcon: const SizedBox(width: 24, height: 24),
      checkOffIcon: const SizedBox(width: 24, height: 24),
      child: const RegistrationPersonalData(),
    );
  }
}

Future<void> _pump(WidgetTester tester, ThemeData theme) {
  return tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: BlocProvider(
          create: (_) => RegistrationCubit(authService: _MockAuth()),
          child: const _Host(),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('the consent link takes its colour from the theme in light and dark', (tester) async {
    await _pump(tester, AppTheme.light);
    expect(_linkSpan(tester).style?.color, AppTheme.light.colorScheme.primary);

    await _pump(tester, AppTheme.dark);
    await tester.pumpAndSettle();
    expect(_linkSpan(tester).style?.color, AppTheme.dark.colorScheme.primary);
    expect(_linkSpan(tester).style?.color, isNot(Colors.blue));
  });

  testWidgets('one tap recognizer is kept across rebuilds', (tester) async {
    await _pump(tester, AppTheme.light);
    final first = _linkSpan(tester).recognizer;
    expect(first, isA<TapGestureRecognizer>());

    await _pump(tester, AppTheme.dark);
    await tester.pumpAndSettle();

    expect(identical(_linkSpan(tester).recognizer, first), isTrue);
  });
}
