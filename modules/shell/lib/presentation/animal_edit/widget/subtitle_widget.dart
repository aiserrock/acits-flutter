import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart' show AppColorsX;

class SubtitleWidget extends StatelessWidget {
  const SubtitleWidget({required this.title, this.actions, super.key});

  final String title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, left: 16.0, bottom: 8.0),
      child: Row(
        children: [
          Expanded(child: Text(title, style: context.appTextStyles.sectionTitle)),
          if (actions != null && actions!.isNotEmpty) const SizedBox(width: 16.0),
          ...?actions,
        ],
      ),
    );
  }
}
