part of 'animal_detail_screen.dart';

/// Сегмент-переключатель вкладок карточки.
extension _AnimalDetailTabs on _AnimalDetailViewState {
  bool get _isDarkTheme => Theme.of(context).brightness == Brightness.dark;

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<int>(
          children: <int, Widget>{
            0: _buildTabIcon(Assets.icon.animalFace, 0),
            1: _buildTabIcon(Assets.icon.prescription, 1),
            2: _buildTabIcon(Assets.icon.curator, 2),
            3: _buildTabIcon(Assets.icon.applicant, 3),
            4: _buildTabIcon(Assets.icon.comment, 4),
          },
          groupValue: _currentTab,
          // Тема-зависимая раскраска (раньше была захардкожена под светлую):
          //  • светлая: сиреневая дорожка + белый thumb + акцентная активная иконка;
          //  • тёмная: тёмная дорожка + сиреневый thumb + белая активная иконка.
          thumbColor: _isDarkTheme ? Theme.of(context).colorScheme.primary : Colors.white,
          backgroundColor: _isDarkTheme
              ? Theme.of(context).colorScheme.surfaceContainerHigh
              : context.appColors.indicatorActive,
          onValueChanged: _selectTab,
        ),
      ),
    );
  }

  /// Иконка вкладки сегмент-контрола. По дизайну: активная — акцентный цвет
  /// (`primary`) на белом thumb; неактивная — белая на сиреневой дорожке.
  Widget _buildTabIcon(SvgGenImage icon, int index) {
    final isActive = _currentTab == index;
    // Активная иконка контрастна к thumb, неактивная — к дорожке:
    //  • светлая: активная = акцент #6776E0 на белом thumb; неактивная = белая;
    //  • тёмная: активная = белая на сиреневом thumb; неактивная = приглушённо-светлая.
    final Color color;
    if (_isDarkTheme) {
      color = isActive ? Theme.of(context).colorScheme.onPrimary : Colors.white70;
    } else {
      color = isActive ? _kBrandAccent : Colors.white;
    }
    return Padding(
      key: AnimalDetailTestKeys.tabs[index],
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: icon.svg(height: 28.0, width: 28.0, colorFilter: ColorFilter.mode(color, BlendMode.srcIn)),
    );
  }
}
