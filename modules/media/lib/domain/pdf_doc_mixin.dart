import 'dart:typed_data';

/// Провайдер байтов PDF-документа. Байты (а не File) — единый кроссплатформенный
/// формат: `pdfx` рендерит их через `PdfDocument.openData` на всех платформах,
/// включая web, где файловой системы нет. Раньше здесь был
/// `Future<File> Function()`, что жёстко привязывало просмотр PDF к mobile.
typedef PdfDocFetcher = Future<Uint8List> Function();
