/// Порт API локального бэкенда acits-backend.
const localApiPort = 8000;

/// Хост по умолчанию: симулятор iOS напрямую, Android через
/// `adb reverse tcp:8000 tcp:8000`. Для iPhone по Wi-Fi — IP компьютера.
const localDefaultHost = 'localhost';

final _hostPattern = RegExp(r'^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?$');

/// Хост без схемы, порта и пути: IPv4 или имя.
bool isValidLocalHost(String host) => _hostPattern.hasMatch(host);

/// Адрес API локального бэкенда на [host].
String localApiUrl(String host) => 'http://$host:$localApiPort';
