import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'package:auth/domain/domain.dart';
import 'package:auth/presentation/registration/registration.dart';

/// [InheritedWidget], раздающий [RegistrationFormControllers] и app-зависимости
/// (роутер, иконки чекбокса) детям экрана.
class RegistrationScope extends InheritedWidget {
  const RegistrationScope({
    required this.forms,
    required this.router,
    required this.checkOnIcon,
    required this.checkOffIcon,
    required super.child,
    super.key,
  });

  final RegistrationFormControllers forms;
  final AuthRouterService router;
  final Widget checkOnIcon;
  final Widget checkOffIcon;

  /// The scope itself: for children that need the checkbox icons as well as the forms.
  static RegistrationScope scopeOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RegistrationScope>();
    assert(scope != null, 'RegistrationScope not found in context');
    return scope!;
  }

  static RegistrationFormControllers of(BuildContext context) => scopeOf(context).forms;

  static AuthRouterService routerOf(BuildContext context) => scopeOf(context).router;

  @override
  bool updateShouldNotify(RegistrationScope oldWidget) =>
      oldWidget.forms != forms ||
      oldWidget.router != router ||
      oldWidget.checkOnIcon != checkOnIcon ||
      oldWidget.checkOffIcon != checkOffIcon;
}
