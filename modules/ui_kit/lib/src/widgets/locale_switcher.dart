import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

import '../../gen/assets.gen.dart';

/// Поддерживаемые языки приложения с флагами (для переключателя локали).
///
/// Флаги — SVG из ассетов дизайн-системы.
enum AppLocale {
  ru(locale: Locale('ru'), title: 'Русский', code: 'RU'),
  en(locale: Locale('en'), title: 'English', code: 'EN');

  const AppLocale({required this.locale, required this.title, required this.code});

  /// Locale для `context.setLocale`.
  final Locale locale;

  /// Название языка на самом языке.
  final String title;

  /// Короткий код для компактного отображения (RU/EN).
  final String code;

  /// SVG-флаг страны.
  SvgGenImage get flag => switch (this) {
    AppLocale.ru => Assets.icon.flagRu,
    AppLocale.en => Assets.icon.flagEn,
  };

  /// Подобрать [AppLocale] по коду языка текущей локали; дефолт — ru.
  static AppLocale fromLanguageCode(String? code) {
    return AppLocale.values.firstWhere((e) => e.locale.languageCode == code?.toLowerCase(), orElse: () => AppLocale.ru);
  }
}

/// Компактный переключатель языка: два флажка ru/en в ряд.
///
/// Активный язык подсвечен (рамка + полная непрозрачность), неактивный
/// приглушён. Тап по флагу сразу применяет локаль через `context.setLocale`
/// (easy_localization) — без промежуточного bottom-sheet.
class LocaleSwitcher extends StatelessWidget {
  const LocaleSwitcher({this.size = 20.0, super.key});

  /// Размер флага в пикселях (без учёта рамки/паддинга).
  final double size;

  /// Key of the flag button of [locale], for tests: the buttons carry no text.
  static Key keyFor(AppLocale locale) => ValueKey('localeSwitcher.${locale.name}');

  @override
  Widget build(BuildContext context) {
    final current = AppLocale.fromLanguageCode(context.locale.languageCode);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final item in AppLocale.values) ...[
          _FlagButton(
            key: LocaleSwitcher.keyFor(item),
            item: item,
            size: size,
            selected: item == current,
            onTap: () => context.setLocale(item.locale),
          ),
          if (item != AppLocale.values.last) const SizedBox(width: 8.0),
        ],
      ],
    );
  }
}

class _FlagButton extends StatelessWidget {
  const _FlagButton({required this.item, required this.size, required this.selected, required this.onTap, super.key});

  final AppLocale item;
  final double size;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: selected ? 1.0 : 0.4,
        child: Container(
          padding: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: selected ? scheme.primary : Colors.transparent, width: 1.5),
          ),
          child: item.flag.svg(width: size, height: size),
        ),
      ),
    );
  }
}
