import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:media/presentation/photo_editor/photo_editor_screen.dart';
import 'package:pro_image_editor/pro_image_editor.dart';

/// The editor screen closes itself exactly once. The callbacks are driven the
/// way the editor runs them: on "done" `onImageEditingComplete` and then
/// `onCloseEditor`, on the cross or back only `onCloseEditor`.
void main() {
  late List<Uint8List> kept;
  late int closes;
  late ProImageEditorCallbacks callbacks;

  setUp(() {
    kept = [];
    closes = 0;
    callbacks = editorCallbacks(keep: kept.add, close: () => closes++);
  });

  test('"done" closes once, after the edited bytes are kept', () async {
    final edited = Uint8List.fromList([1, 2, 3]);

    await callbacks.onImageEditingComplete!(edited);
    expect(closes, 0, reason: 'the bytes arrive before the close; closing here took the screen below along');

    callbacks.onCloseEditor!(EditorMode.main);
    expect(closes, 1);
    expect(kept.single, edited);
  });

  test('the cross closes once and keeps nothing', () {
    callbacks.onCloseEditor!(EditorMode.main);

    expect(closes, 1);
    expect(kept, isEmpty);
  });
}
