/// Типизированные кодеки path/query-параметров: единое место разбора «строка из
/// URL → значение» с безопасными фолбэками, чтобы билдеры роутов не разводили
/// `int.tryParse(state.pathParameters[...])` по месту.
abstract final class RouteParams {
  const RouteParams._();

  /// Необязательный int из path или query. `null` — параметра нет или он не
  /// число: билдер роута показывает экран ошибки, а не падает на `int.parse`.
  static int? optionalInt(Map<String, String> parameters, String key) {
    return int.tryParse(parameters[key] ?? '');
  }

  static bool boolFlag(Map<String, String> queryParameters, String key) {
    return queryParameters[key] == 'true';
  }

  static String? optionalString(Map<String, String> queryParameters, String key) {
    final value = queryParameters[key];
    return (value == null || value.isEmpty) ? null : value;
  }
}
