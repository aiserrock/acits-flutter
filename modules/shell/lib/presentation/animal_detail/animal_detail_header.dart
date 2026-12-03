part of 'animal_detail_screen.dart';

/// Шапка карточки: пейджер фотографий, имя и номер поверх фото, схлопнутый
/// заголовок с аватаром, кнопки «назад» и «поделиться».
extension _AnimalDetailHeader on _AnimalDetailViewState {
  SliverAppBar _buildHeader(BuildContext context, Animal animal) {
    return SliverAppBar(
      flexibleSpace: FlexibleSpaceBar(
        centerTitle: true,
        collapseMode: CollapseMode.pin,
        title: _buildHeaderTitle(context, animal),
        background: _buildHeaderImagePager(context, animal),
      ),
      elevation: 2.0,
      pinned: true,
      expandedHeight: _expandedHeight,
      collapsedHeight: _collapsedHeight,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shadowColor: Colors.transparent,
      automaticallyImplyLeading: false,
      centerTitle: true,
      titleSpacing: .0,
      floating: true,
    );
  }

  Widget _buildHeaderTitle(BuildContext context, Animal animal) {
    // На web URL картинки должен идти через CORS-прокси (как большое фото в
    // пейджере). Без обёртки браузер блокирует запрос → в кружке заглушка.
    final avatar = UrlCorsProxy.add(animal.thumb);
    return Column(
      children: [
        DefaultAppBar(
          titleString: LocaleKeys.animalCardTitle.tr(),
          onBackPressure: Navigator.of(context).pop,
          elevation: .0,
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: ValueListenableBuilder<double>(
              valueListenable: _titleOpacity,
              // child не зависит от opacity — строится один раз, ребилдится
              // только обёртка Opacity при скролле.
              child: Row(
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(30.0),
                    onTap: () => _onPhotoPressed(context, animal),
                    child: avatar != null
                        ? ShimmerNetworkImage(url: avatar, width: 60.0, height: 60.0, radius: 30.0)
                        : _buildAddPhotoIcon(context, 30.0),
                  ),
                  const SizedBox(width: 16.0),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(animal.name, style: context.appTextStyles.displayName, maxLines: 3),
                      const SizedBox(height: 8.0),
                      Text(
                        animal.id.toString(),
                        style: context.appTextStyles.recordId.copyWith(color: context.appColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              builder: (context, opacity, child) {
                // While the collapsed title is fully transparent it must not take
                // taps either: its invisible name and id sat over the photo and
                // swallowed the tap that opens the gallery.
                return IgnorePointer(
                  ignoring: opacity == 0,
                  child: Opacity(opacity: Curves.easeInOutExpo.transform(opacity), child: child),
                );
              },
            ),
          ),
        ),
        SizedBox(height: 56.0, child: _buildTabBar()),
      ],
    );
  }

  Widget _buildAddPhotoIcon(BuildContext context, double radius) {
    return Container(
      height: radius * 2,
      width: radius * 2,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(child: Icon(Icons.add_a_photo_outlined, color: Theme.of(context).colorScheme.primary, size: 32.0)),
    );
  }

  Widget _buildHeaderImagePager(BuildContext context, Animal animal) {
    return Stack(
      children: [
        if (animal.images.isEmpty)
          Center(
            child: CupertinoButton(
              onPressed: () => _onPhotoPressed(context, animal),
              child: _buildAddPhotoIcon(context, 60.0),
            ),
          ),
        if (animal.images.isNotEmpty)
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 100.0),
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(16.0),
                  bottomRight: Radius.circular(16.0),
                ),
                child: PageView(
                  controller: _imagePageController,
                  children: animal.images.map<Widget>((image) {
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: ShimmerNetworkImage(url: UrlCorsProxy.add(image.medium), fit: BoxFit.cover),
                        ),
                        Positioned.fill(
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              splashColor: Theme.of(context).colorScheme.primary.withValues(alpha: .4),
                              onTap: () => _onPhotoPressed(context, animal),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        _buildHeaderExpandedTitle(context, animal),
        _buildHeaderImageIndicator(context, animal),
      ],
    );
  }

  Widget _buildHeaderExpandedTitle(BuildContext context, Animal animal) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, right: 16.0, bottom: 116.0),
      child: Align(
        alignment: Alignment.bottomLeft,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(4.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .3),
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                animal.name,
                style: context.appTextStyles.displayName.copyWith(color: Theme.of(context).colorScheme.onPrimary),
                maxLines: 3,
              ),
            ),
            const SizedBox(height: 4.0),
            Container(
              padding: const EdgeInsets.all(4.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: .3),
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                animal.id.toString(),
                style: context.appTextStyles.recordId.copyWith(color: Theme.of(context).colorScheme.onPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderImageIndicator(BuildContext context, Animal animal) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8.0),
        child: Row(
          children: [
            DefaultIconButton(
              icon: Icon(Icons.arrow_back_ios, color: Theme.of(context).colorScheme.primary),
              onPressed: Navigator.of(context).pop,
            ),
            const Spacer(),
            if (animal.images.length > 1)
              SmoothPageIndicator(
                controller: _imagePageController,
                count: animal.images.length,
                effect: ExpandingDotsEffect(
                  activeDotColor: context.appColors.indicatorActive,
                  dotColor: context.appColors.indicatorInactive,
                  dotHeight: 8.0,
                  dotWidth: 8.0,
                  strokeWidth: 16.0,
                ),
              ),
            const Spacer(),
            DefaultIconButton(
              icon: Icon(Icons.share_outlined, color: Theme.of(context).colorScheme.primary),
              onPressed: () {
                unawaited(
                  context.push(
                    AppRoutes.docViewerPath(
                      DocKind.animalCard,
                      widget.id,
                      title: '${LocaleKeys.mainAnimal.tr()} ${widget.id}',
                      fileName: 'animal_${widget.id}.pdf',
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
