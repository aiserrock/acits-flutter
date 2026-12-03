import 'package:flutter/widgets.dart';

/// Ключи виджетов экранов входа, по которым их находят тесты.
///
/// Виджет-тесты пакета и сквозные сценарии (`integration_test/`) берут ключи
/// отсюда: строка, набранная в двух местах, расходится молча, и тест перестаёт
/// находить поле.
abstract final class AuthTestKeys {
  /// Поле логина на форме входа.
  static const loginName = Key('loginFormNameInputTextField');

  /// Поле пароля на форме входа.
  static const loginPassword = Key('loginFormPassInputTextField');

  /// Новый пароль на экране сброса.
  static const newPassword = Key('newPassword');

  /// Повтор нового пароля на экране сброса.
  static const repeatPassword = Key('repeatPassword');
}
