import 'dart:typed_data';

/// Порт загрузки байтов изображения по URL.
///
/// Галерея докачивает оригинал уже загруженного фото, чтобы открыть его в
/// редакторе. Транспорт (HTTP-клиент) живёт в приложении: модуль media о нём
/// не знает.
abstract interface class ImageBytesLoader {
  /// Байты изображения по [url]; `null`, если загрузить не удалось.
  Future<Uint8List?> load(String url);
}
