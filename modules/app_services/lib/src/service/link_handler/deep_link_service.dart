import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:auth/auth.dart' show AuthDeepLinkHandler;
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'package:di/di.dart';
import 'package:navigation/navigation.dart';
import 'package:util/util.dart';

@singleton
class DeepLinkService implements Disposable, AuthDeepLinkHandler {
  DeepLinkService() {
    getInitialLink().then((value) => _unhandledInitLink = value);
    _subscription = _instance.stringLinkStream.listen(onLinkHandle);
  }

  StreamSubscription<String>? _subscription;

  AppLinks? _appLinksInstance;

  AppLinks get _instance => _appLinksInstance ??= AppLinks();

  String? _unhandledInitLink;

  @override
  FutureOr<void> onDispose() {
    _subscription?.cancel();
  }

  /// Линк, с которым было запущено приложение
  Future<String?> getInitialLink() => _instance.getInitialLinkString();

  /// Однократно получить и сбросить линк, с которым было запущено приложение
  @override
  String? getResetInitLink() {
    final out = _unhandledInitLink;
    _unhandledInitLink = null;
    return out;
  }

  /// Обработчик линков, приходящих в процессе работы приложения. Назначение
  /// определяет [deepLinkTarget]; окончательная проверка доверенного хоста —
  /// в [EmailConfirmRepository] и на экране сброса пароля.
  @override
  void onLinkHandle(String link) {
    final target = deepLinkTarget(link);
    // Сама ссылка в лог не попадает: в ней одноразовый токен подтверждения
    // почты или сброса пароля, а info-записи уходят в отчёты о сбоях.
    Log.info('Deeplink received: ${target?.name ?? 'ignored'}');
    final route = switch (target) {
      DeepLinkTarget.emailConfirmation => Routes.emailConfirmation,
      // The screen re-checks the host and extracts uidb64/token itself.
      DeepLinkTarget.passwordReset => Routes.resetPassword,
      null => null,
    };
    if (route != null) getIt<GoRouter>().push('$route?link=${Uri.encodeComponent(link)}');
  }
}

/// Экран, на который ведёт входящая ссылка.
enum DeepLinkTarget { emailConfirmation, passwordReset }

/// Определяет назначение входящей ссылки по её пути; `null` — ссылка не наша.
///
/// Ссылка приходит извне, поэтому смотрим на разобранный URL (есть хост, путь
/// содержит нужный маршрут API), а не на подстроку всей строки: иначе под
/// условие попадает и `https://evil.test/?x=api/v1/users/verify-email`.
DeepLinkTarget? deepLinkTarget(String link) {
  final uri = Uri.tryParse(link);
  if (uri == null || !uri.hasAuthority) return null;
  if (uri.path.contains('/api/v1/users/verify-email')) return DeepLinkTarget.emailConfirmation;
  if (uri.path.contains('/api/v1/users/reset-password/confirm/')) return DeepLinkTarget.passwordReset;
  return null;
}
