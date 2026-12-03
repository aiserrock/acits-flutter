import 'package:auth/auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:ui_kit/ui_kit.dart' show AppTheme;

class _MockAuth extends Mock implements AuthSessionApi {}

class _MockRouter extends Mock implements AuthRouterService {}

late RegistrationFormControllers _forms;

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this);

  @override
  void initState() {
    super.initState();
    _forms = RegistrationFormControllers(tabController: _tabs);
  }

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
      child: const SingleChildScrollView(child: RegistrationOrgForm()),
    );
  }
}

/// Without EasyLocalization in the tree `tr()` returns the key, so fields are
/// found by the key of their label.
Finder _field(String labelKey) => find.widgetWithText(TextFormField, labelKey);

void main() {
  testWidgets('the organisation name typed into the form is what registration sends', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: BlocProvider(
            create: (_) => RegistrationCubit(authService: _MockAuth()),
            child: const _Host(),
          ),
        ),
      ),
    );

    await tester.enterText(_field('loginLoginLabel *'), 'ivan');
    await tester.enterText(_field('regOrgName'), 'Добрые лапы');
    await tester.pump();

    expect(_forms.buildAdmin().shelterName, 'Добрые лапы');
    // The two fields used to share one controller and overwrite each other.
    expect(_forms.orgLoginController.text, 'ivan');
  });
}
