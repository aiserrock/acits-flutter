import 'package:material_ui/material_ui.dart';
import 'package:ui_kit/ui_kit.dart' show AppTheme;

import 'package:animals/domain/domain.dart';

/// Цвет-заглушка для статусов без назначенного цвета. Статус-цвета — это данные
/// (не chrome темы), поэтому литералы, а не токены темы. Значения перенесены
/// из старого `AnimalX.statusColor`.
const Color _fallbackStatusColor = Color(0xFF9395A7);

/// Цвет индикатора-точки статуса в карточке списка.
extension AnimalStatusColorX on AnimalStatus {
  Color get dotColor {
    switch (this) {
      case AnimalStatus.released:
        return const Color(0xFF54D4D4);
      case AnimalStatus.inTheShelter:
        // The brand colour. It used to be a literal one unit off it (0xFF6775E0).
        return AppTheme.brand;
      case AnimalStatus.overexposure:
        return const Color(0xFFF2984A);
      case AnimalStatus.hospital:
        return const Color(0xFFA156EB);
      case AnimalStatus.attached:
        return const Color(0xFF279754);
      case AnimalStatus.preparingToRelease:
      case AnimalStatus.death:
      case AnimalStatus.euthanasia:
      case AnimalStatus.inClinic:
      case AnimalStatus.unknown:
        return _fallbackStatusColor;
    }
  }
}
