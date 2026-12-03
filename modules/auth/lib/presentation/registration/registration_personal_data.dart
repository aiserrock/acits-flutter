import 'dart:async';
import 'package:localization/localization.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:auth/presentation/registration/registration.dart';

const _termsUrl = 'https://app.acits.ru/privacy-policy';

/// переключатель персональных данных
class RegistrationPersonalData extends StatefulWidget {
  const RegistrationPersonalData({super.key});

  @override
  State<RegistrationPersonalData> createState() => _RegistrationPersonalDataState();
}

class _RegistrationPersonalDataState extends State<RegistrationPersonalData> {
  // Живёт вместе с виджетом: распознаватель жестов держит ресурсы, пока его не
  // освободят, а создавать новый на каждую перестройку значит терять прежние.
  late final TapGestureRecognizer _termsRecognizer = TapGestureRecognizer()..onTap = _onPrivateTermsPressed;

  @override
  void dispose() {
    _termsRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = RegistrationScope.scopeOf(context);
    final theme = Theme.of(context);
    return Row(
      children: [
        BlocSelector<RegistrationCubit, RegistrationState, bool>(
          selector: (state) => state.agreedToPolicy,
          builder: (context, agreed) {
            return CupertinoButton(
              padding: const EdgeInsets.only(right: 8.0, bottom: 8.0),
              onPressed: context.read<RegistrationCubit>().togglePersonData,
              child: AnimatedCrossFade(
                firstChild: scope.checkOnIcon,
                secondChild: scope.checkOffIcon,
                crossFadeState: agreed ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                duration: kTabScrollDuration,
              ),
            );
          },
        ),
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: LocaleKeys.regAgreePersonalDataPart0.tr()),
                TextSpan(
                  text: LocaleKeys.regAgreePersonalDataPart1.tr(),
                  // Акцент темы, а не фиксированный синий: в тёмной теме он
                  // осветлён и остаётся читаемым на тёмном фоне.
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    decoration: TextDecoration.underline,
                    decorationColor: theme.colorScheme.primary,
                  ),
                  recognizer: _termsRecognizer,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _onPrivateTermsPressed() {
    // url_launcher вместо flutter_web_browser (нет web-поддержки). На web
    // открывает новую вкладку, на мобильных — внешний браузер.
    unawaited(launchUrl(Uri.parse(_termsUrl), mode: LaunchMode.externalApplication));
  }
}
