import 'dart:async';
import 'package:util/util.dart' show Failure, NoInternet, ServerFailure, Timeout;
import 'package:ui_kit/ui_kit.dart';
import 'package:localization/localization.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

import 'package:auth/presentation/registration/registration.dart';

/// Кнопка Зарегистрироваться
class RegistrationSubmitBtn extends StatelessWidget {
  const RegistrationSubmitBtn({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<RegistrationCubit, RegistrationState, bool>(
      selector: (state) => state.submitting,
      builder: (context, isLoading) {
        return !isLoading
            ? PrimaryButton(
                onPressed: () => _onSubmit(context),
                text: LocaleKeys.loginToRegistration.tr().toUpperCase(),
              )
            : Shimmer.fromColors(
                baseColor: Theme.of(context).colorScheme.primary,
                highlightColor: Theme.of(context).colorScheme.surface,
                child: PrimaryButton(onPressed: () {}, text: LocaleKeys.loginToRegistration.tr().toUpperCase()),
              );
      },
    );
  }

  Future<void> _onSubmit(BuildContext context) async {
    final cubit = context.read<RegistrationCubit>();
    final forms = RegistrationScope.of(context);
    final state = cubit.state;
    if (state.submitting) return;

    if (state.tabIndex == 0) {
      if (!(forms.orgUserForm.currentState?.validate() ?? false) ||
          !(forms.orgForm.currentState?.validate() ?? false)) {
        return;
      }
    } else {
      if (!(forms.customerForm.currentState?.validate() ?? false) ||
          !(forms.customerRoleForm.currentState?.validate() ?? false)) {
        return;
      }
    }

    if (!state.agreedToPolicy) {
      _showSnack(forms, LocaleKeys.regNeedConfirmPolicy.tr());
      return;
    }

    final navigator = Navigator.of(context);
    final result = state.tabIndex == 0
        ? await cubit.submitAdmin(forms.buildAdmin())
        : await cubit.submitCustomer(forms.buildCustomer(shelter: state.shelter, role: state.role));
    result?.fold((failure) => _showSnack(forms, failure.registrationMessage()), (_) => _onSuccess(navigator));
  }

  void _onSuccess(NavigatorState navigator) {
    navigator.pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          body: SafeArea(
            child: SuccessHolderWidget(
              onPressed: navigator.pop,
              title: LocaleKeys.regTUPtitle.tr(),
              message: LocaleKeys.regTUPmsg.tr(),
              button: LocaleKeys.commonClose.tr().toUpperCase(),
            ),
          ),
        ),
      ),
    );
  }

  void _showSnack(RegistrationFormControllers forms, String msg) {
    final ctx = forms.scaffoldKey.currentContext;
    if (ctx != null) {
      ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(SnackBar(content: Text(msg)));
    }
  }
}

/// Кнопка Войти
class RegistrationLoginBtn extends StatelessWidget {
  const RegistrationLoginBtn({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(LocaleKeys.regHaveAccount.tr()),
        Builder(
          builder: (context) {
            return MaterialButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                LocaleKeys.loginEntryBtn.tr(),
                style: TextStyle(color: Theme.of(context).colorScheme.primary),
              ),
            );
          },
        ),
      ],
    );
  }
}

extension _RegistrationFailureX on Failure {
  /// Отказ 4xx несёт объяснение сервера (какое поле не прошло) — показываем его.
  String registrationMessage() => switch (this) {
    ServerFailure(:final note?) when note.isNotEmpty => note,
    NoInternet() => LocaleKeys.errorInternetFailMsg.tr(),
    Timeout() => LocaleKeys.errorTimeoutFailMsg.tr(),
    _ => LocaleKeys.errorDefaultMsg.tr(),
  };
}
