import 'dart:async';
import 'package:di/di.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _proxyKey = 'proxy';
const _proxyEnabledKey = 'proxyEnabled';
const _baseUrl = 'baseUrl';
const _customUrlKey = 'customUrl';
const _localHostKey = 'localHost';

/// Хранилище debug-настроек (dev-сборка), переживает перезапуск приложения.
///
/// - [baseUrl] — выбранный контур из списка (prod/stage/dev-N) либо custom URL.
/// - [customUrl] — последний введённый custom/mockoon адрес (запоминается
///   отдельно, чтобы не терялся при переключении на другой контур).
/// - [localHost] — хост локального бэкенда (порт фиксирован).
/// - [proxy] / [proxyEnabled] — адрес и флаг прокси (Charles/mitmproxy).
@injectable
@dev
class DebugPreferenceStorage {
  // Читается лениво, а не через конструктор: DebugService (жадный синглтон
  // dev-контейнера) создаётся раньше, чем модуль app_services регистрирует
  // SharedPreferences.
  SharedPreferences get _sp => getIt.get<SharedPreferences>();

  set proxy(String? proxyUrl) {
    if (proxyUrl != null) {
      unawaited(_sp.setString(_proxyKey, proxyUrl));
    } else {
      unawaited(_sp.remove(_proxyKey));
    }
  }

  String? get proxy => _sp.getString(_proxyKey);

  /// Включён ли прокси (Charles). При выключенном — адрес не применяется.
  set proxyEnabled(bool value) => _sp.setBool(_proxyEnabledKey, value);

  bool get proxyEnabled => _sp.getBool(_proxyEnabledKey) ?? false;

  set baseUrl(String? baseUrl) {
    if (baseUrl != null) {
      unawaited(_sp.setString(_baseUrl, baseUrl));
    } else {
      unawaited(_sp.remove(_baseUrl));
    }
  }

  String? get baseUrl => _sp.getString(_baseUrl);

  /// Последний введённый custom/mockoon URL (сохраняется независимо от того,
  /// выбран ли сейчас контур Custom).
  set customUrl(String? url) {
    if (url != null) {
      unawaited(_sp.setString(_customUrlKey, url));
    } else {
      unawaited(_sp.remove(_customUrlKey));
    }
  }

  String? get customUrl => _sp.getString(_customUrlKey);

  set localHost(String? host) {
    if (host != null) {
      unawaited(_sp.setString(_localHostKey, host));
    } else {
      unawaited(_sp.remove(_localHostKey));
    }
  }

  String? get localHost => _sp.getString(_localHostKey);
}
