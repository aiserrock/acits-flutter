import 'dart:async';
import 'package:ui_kit/ui_kit.dart';
import 'package:localization/localization.dart';
import 'package:collection/collection.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_keyboard_visibility/flutter_keyboard_visibility.dart';

import 'package:auth/domain/domain.dart';
import 'package:auth/presentation/registration/registration.dart';

/// Экран регистрации
class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({
    required this.authService,
    required this.router,
    required this.appLogo,
    required this.checkOnIcon,
    required this.checkOffIcon,
    super.key,
  });

  final AuthSessionApi authService;
  final AuthRouterService router;
  final Widget appLogo;
  final Widget checkOnIcon;
  final Widget checkOffIcon;

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> with TickerProviderStateMixin {
  late final TabController _tabController;
  late final RegistrationCubit _cubit;
  late final RegistrationFormControllers _forms;

  @override
  void initState() {
    super.initState();
    _cubit = RegistrationCubit(authService: widget.authService);
    _tabController = TabController(initialIndex: 0, length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    _forms = RegistrationFormControllers(tabController: _tabController);
  }

  void _onTabChanged() {
    _cubit.onTabChanged(_tabController.index);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    _forms.disposeControllers();
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: RegistrationScope(
        forms: _forms,
        router: widget.router,
        checkOnIcon: widget.checkOnIcon,
        checkOffIcon: widget.checkOffIcon,
        child: Scaffold(
          key: _forms.scaffoldKey,
          appBar: AppBar(
            backgroundColor: Theme.of(context).colorScheme.surface,
            shadowColor: Colors.transparent,
            title: widget.appLogo,
            centerTitle: true,
            leading: IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: () => Navigator.of(context).pop(),
              icon: Icon(Icons.arrow_back_ios, color: Theme.of(context).colorScheme.primary),
            ),
            bottom: _buildTabs(context),
          ),
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: KeyboardDismissOnTap(
            child: ContentWidth(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: BlocSelector<RegistrationCubit, RegistrationState, int>(
                  selector: (state) => state.tabIndex,
                  builder: (_, tabIndex) {
                    final current = tabIndex == 0 ? CrossFadeState.showFirst : CrossFadeState.showSecond;
                    return AnimatedCrossFade(
                      firstChild: const RegistrationOrgForm(),
                      secondChild: const RegistrationCustomerForm(),
                      crossFadeState: current,
                      duration: kTabScrollDuration,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildTabs(BuildContext context) {
    return TabBar(
      indicatorColor: Theme.of(context).colorScheme.primary,
      indicatorWeight: 4.0,
      tabs: [LocaleKeys.regOrg.tr(), LocaleKeys.regUser.tr()]
          .mapIndexed<Widget>(
            (index, tab) => BlocSelector<RegistrationCubit, RegistrationState, int>(
              selector: (state) => state.tabIndex,
              builder: (_, current) {
                return SizedBox(
                  height: kTextTabBarHeight,
                  child: Center(
                    child: Text(
                      tab,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: current == index
                            ? Theme.of(context).colorScheme.primary
                            : context.appColors.textSecondary,
                      ),
                      maxLines: 2,
                    ),
                  ),
                );
              },
            ),
          )
          .toList(),
      controller: _tabController,
    );
  }
}
