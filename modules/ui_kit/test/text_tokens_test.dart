import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart';

/// Reads the tokens inside a running app, where the theme is fully resolved.
Future<(AppTextStyles, ThemeData)> _styles(WidgetTester tester, ThemeData theme) async {
  late AppTextStyles styles;
  late ThemeData ambient;
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Builder(
        builder: (context) {
          styles = context.appTextStyles;
          ambient = Theme.of(context);
          return const SizedBox();
        },
      ),
    ),
  );
  return (styles, ambient);
}

/// The semantic text styles screens use instead of inline `fontSize:` and
/// `TextStyle(...)`. The numbers are the sizes the screens had before the
/// tokens existed: a change here changes how the app looks.
void main() {
  for (final (name, theme) in [('light', AppTheme.light), ('dark', AppTheme.dark)]) {
    testWidgets('sizes, weights and colours in the $name theme', (tester) async {
      final (styles, ambient) = await _styles(tester, theme);
      final scheme = ambient.colorScheme;
      final secondary = ambient.extension<AppColors>()!.textSecondary;

      expect(styles.sectionTitle.fontSize, 22.0);
      expect(styles.sectionTitle.fontWeight, FontWeight.w500);
      expect(styles.sectionTitle.color, scheme.onSurface);

      expect(styles.value.fontSize, 16.0);
      expect(styles.value.color, scheme.onSurface);

      expect(styles.emptyState.fontSize, 16.0);
      expect(styles.emptyState.color, secondary);

      expect(styles.displayName.fontSize, 24.0);
      expect(styles.displayName.color, scheme.onSurface);

      expect(styles.recordId.fontSize, 16.0);
      expect(styles.recordId.fontWeight, FontWeight.w500);

      expect(styles.caption.fontSize, 12.0);
      expect(styles.caption.color, secondary);
    });

    testWidgets('action, field and badge tokens in the $name theme', (tester) async {
      final (styles, ambient) = await _styles(tester, theme);
      final scheme = ambient.colorScheme;
      final secondary = ambient.extension<AppColors>()!.textSecondary;

      expect(styles.listRecordId.fontSize, 16.0);
      expect(styles.listRecordId.height, ambient.textTheme.bodyMedium!.height);

      expect(styles.drawerTitle.fontSize, 24.0);
      expect(styles.drawerTitle.fontWeight, FontWeight.w500);

      expect(styles.link.color, scheme.primary);
      expect(styles.secondaryAction.color, secondary);
      expect(styles.destructiveAction.color, scheme.error);

      expect(styles.fieldLabel(focused: true).color, scheme.primary);
      expect(styles.fieldLabel(focused: false).color, secondary);
      expect(styles.collapsedFieldError.fontSize, 0.0);

      final badge = styles.counterBadge(scheme.onPrimary);
      expect(badge.fontSize, 10.0);
      expect(badge.height, 1.5);
      expect(badge.fontWeight, FontWeight.w600);
      expect(badge.color, scheme.onPrimary);
    });

    testWidgets('tokens keep the line height of the slot they are built from ($name)', (tester) async {
      final (styles, ambient) = await _styles(tester, theme);

      expect(styles.sectionTitle.height, ambient.textTheme.titleLarge!.height);
      expect(styles.value.height, ambient.textTheme.bodyLarge!.height);
      expect(styles.displayName.height, ambient.textTheme.bodyLarge!.height);
      expect(styles.recordId.height, ambient.textTheme.titleLarge!.height);
      // The slot heights exist only in a running app: this is why the tokens
      // are derived at read time and not stored in ThemeData.
      expect(ambient.textTheme.titleLarge!.height, isNotNull);
    });
  }
}
