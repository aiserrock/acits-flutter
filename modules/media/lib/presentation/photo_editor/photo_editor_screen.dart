import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// Открыть редактор фото поверх текущего экрана.
///
/// Возвращает отредактированные байты (зум/поворот/обрезка) или `null`, если
/// пользователь отменил. Работает одинаково в web (PWA, CanvasKit) и mobile —
/// всё на [Uint8List], без нативных плагинов и dart:io.
Future<Uint8List?> openPhotoEditor(BuildContext context, Uint8List source) {
  return Navigator.of(context).push<Uint8List>(
    MaterialPageRoute<Uint8List>(fullscreenDialog: true, builder: (_) => PhotoEditorScreen(source: source)),
  );
}

/// Экран редактирования фото поверх [ProImageEditor].
///
/// Включён только crop/rotate (+ пинч-зум и зум двойным тапом в главном
/// редакторе). Остальные редакторы (paint/text/filter/blur/emoji/sticker/tune)
/// выключены — нужны только кадрирование, поворот и приближение.
/// The editor's callbacks for one editing session.
///
/// On "done" the editor calls both of them: first `onImageEditingComplete`
/// with the bytes, then `onCloseEditor`. The cross and back call only
/// `onCloseEditor`. Each callback used to pop the route, so "done" closed the
/// editor and the screen under it, and the edited photo was lost. Now only the
/// close pops ([close]), and the bytes are kept for it ([keep]).
@visibleForTesting
ProImageEditorCallbacks editorCallbacks({required void Function(Uint8List bytes) keep, required VoidCallback close}) {
  return ProImageEditorCallbacks(
    onImageEditingComplete: (bytes) async => keep(bytes),
    onCloseEditor: (mode) => close(),
  );
}

class PhotoEditorScreen extends StatefulWidget {
  const PhotoEditorScreen({required this.source, super.key});

  final Uint8List source;

  @override
  State<PhotoEditorScreen> createState() => _PhotoEditorScreenState();
}

class _PhotoEditorScreenState extends State<PhotoEditorScreen> {
  /// The edited photo, set on "done" and returned when the editor closes.
  Uint8List? _result;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final theme = ThemeData.dark().copyWith(colorScheme: scheme);
    // Редактор держим в колонке ContentWidth.reading по центру: на десктопном
    // браузере холст не растягивается на всё окно, поля по бокам заливаются
    // фоном редактора. На телефоне колонка совпадает с окном.
    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: ContentWidth(
        maxWidth: ContentWidth.reading,
        alignment: Alignment.center,
        child: _buildEditor(context, theme),
      ),
    );
  }

  Widget _buildEditor(BuildContext context, ThemeData theme) {
    return ProImageEditor.memory(
      widget.source,
      callbacks: editorCallbacks(
        keep: (bytes) => _result = bytes,
        close: () {
          if (context.mounted) Navigator.of(context).pop(_result);
        },
      ),
      configs: ProImageEditorConfigs(
        // Пинч-зум и зум двойным тапом по фото — главное требование. tools
        // оставляет в UI только crop/rotate, остальные редакторы скрыты.
        mainEditor: const MainEditorConfigs(
          enableZoom: true,
          enableDoubleTapZoom: true,
          tools: [SubEditorMode.cropRotate],
        ),
        // v14 добавил в набор по умолчанию перспективный наклон (tilt) — оставляем
        // прежний набор инструментов.
        cropRotateEditor: const CropRotateEditorConfigs(
          enableDoubleTap: true,
          tools: [CropRotateTool.rotate, CropRotateTool.flip, CropRotateTool.aspectRatio, CropRotateTool.reset],
        ),
        theme: theme,
      ),
    );
  }
}
