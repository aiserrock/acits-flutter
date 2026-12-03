import 'package:app_services/app_services.dart';
import 'package:injectable/injectable.dart';

/// Регистрация окружения в зависимоcти от flavor
@module
@dev
abstract class EnvDevRegistrer {
  // Контур окружений (app-frontend/app-backend):
  //   prod    → https://app.acits.ru
  //   stage   → https://stage.app.acits.ru
  //   dev-N   → https://dev-N.app.acits.ru (N = 0..3)
  // dev-флейвор по умолчанию стартует с dev-0 (там заведены тестовые аккаунты;
  // на prod/stage их нет). Переключение на любой контур — в debug-экране
  // (см. AcitsEnvUrls / _domainUrlList).
  //
  // `--dart-define=ACITS_API_URL=http://10.0.2.2:3000` направляет dev-сборку на
  // другой адрес без правки кода: локальный Mockoon, сквозные тесты в CI.
  // Адрес, выбранный в debug-экране и сохранённый на устройстве, имеет
  // приоритет над этим значением.
  @dev
  Env createEnv() => Env(devApiUrl(const String.fromEnvironment('ACITS_API_URL')));
}

/// Базовый адрес API dev-сборки: [override] из `--dart-define`, если он задан,
/// иначе контур dev-0. Хвостовые `/` срезаются: клиент сам добавляет `/api/...`.
String devApiUrl(String override) {
  final url = override.trim().replaceAll(RegExp(r'/+$'), '');
  return url.isEmpty ? AcitsEnvUrls.dev(0) : url;
}
