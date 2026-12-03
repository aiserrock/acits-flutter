/// Навигация без `BuildContext`: выход из аккаунта при отзыве сессии и переход
/// по входящей ссылке приходят из сервисов, у которых контекста нет.
///
/// Порт держит сервисы независимыми от роутера и от service locator.
abstract interface class AppNavigator {
  /// Заменить весь стек маршрутом [location] (как `GoRouter.go`).
  void go(String location);

  /// Открыть [location] поверх текущего экрана (как `GoRouter.push`).
  void push(String location);
}

/// [AppNavigator], которому роутер подключают после сборки DI.
///
/// Сервисы создаются раньше роутера: его билдеры сами берут сервисы из
/// контейнера. Приложение регистрирует один [DeferredAppNavigator], отдаёт его
/// сервисам и вызывает [attach], когда роутер готов. Переход до [attach] —
/// ошибка порядка инициализации, поэтому он падает с понятным сообщением.
final class DeferredAppNavigator implements AppNavigator {
  void Function(String location)? _go;
  void Function(String location)? _push;

  /// Подключить действия роутера. Повторный вызов заменяет их (debug-перезапуск
  /// приложения пересоздаёт роутер).
  void attach({required void Function(String location) go, required void Function(String location) push}) {
    _go = go;
    _push = push;
  }

  @override
  void go(String location) => _require(_go)(location);

  @override
  void push(String location) => _require(_push)(location);

  void Function(String) _require(void Function(String)? action) {
    if (action == null) throw StateError('AppNavigator is used before the router is attached');
    return action;
  }
}
