import 'package:util/util.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:localization/localization.dart';
import 'package:animals/animals.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import 'package:media/domain/domain.dart';
import 'package:media/presentation/photo_editor/photo_editor.dart';
import 'package:media/presentation/photo_gallery/cubit/cubit.dart';
import 'package:media/presentation/photo_gallery/widget/widget.dart';

part './widget/corner_clipper.dart';
part './widget/gallery_item.dart';

const _maxCountImages = 6;

/// Целевая ширина плитки галереи (логические px). Сетка добавляет колонки по
/// мере роста окна.
const galleryTileMaxExtent = 180.0;

/// Экран выбора фотографий животного.
class PhotoGalleryScreen extends StatelessWidget {
  const PhotoGalleryScreen({
    required this.animalId,
    required this.repository,
    required this.shelterProvider,
    required this.imageLoader,
    super.key,
  });

  final int animalId;
  final AnimalRepository repository;
  final CurrentShelterProvider shelterProvider;
  final ImageBytesLoader imageLoader;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PhotoGalleryCubit(repository, shelterProvider, imageLoader, animalId: animalId),
      child: const _PhotoGalleryView(),
    );
  }
}

class _PhotoGalleryView extends StatefulWidget {
  const _PhotoGalleryView();

  @override
  State<_PhotoGalleryView> createState() => _PhotoGalleryViewState();
}

class _PhotoGalleryViewState extends State<_PhotoGalleryView> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        shadowColor: Colors.transparent,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(Icons.arrow_back_ios, color: Theme.of(context).colorScheme.primary),
        ),
        title: Text(
          LocaleKeys.galleryChoosePhotos.tr(),
          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
        ),
        centerTitle: true,
      ),
      floatingActionButton: BlocBuilder<PhotoGalleryCubit, PhotoGalleryState>(
        buildWhen: (prev, next) => prev.isSelectorChanged != next.isSelectorChanged,
        builder: (_, state) => state.isSelectorChanged
            ? FloatingActionButton(
                tooltip: LocaleKeys.commonDone.tr(),
                onPressed: _onSubmit,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Icon(Icons.done_all, color: Theme.of(context).colorScheme.onPrimary),
              )
            : const SizedBox(),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    return BlocBuilder<PhotoGalleryCubit, PhotoGalleryState>(
      buildWhen: (prev, next) => prev.data != next.data,
      builder: (context, state) => DataStateBuilder<List<GalleryItemData>>(
        state: state.data,
        loader: (_) => const LoaderHolderWidget(),
        errorBuilder: (context, _) => ErrorHolderWidget(onPressed: () => context.read<PhotoGalleryCubit>().reload()),
        builder: (_, list) => _buildContent(list),
      ),
    );
  }

  Widget _buildContent(List<GalleryItemData> list) {
    final cubit = context.read<PhotoGalleryCubit>();
    // Ленивый builder вместо GridView(children:[...map]) — ячейки (в т.ч.
    // декодирование картинок) строятся по мере прокрутки, а не все сразу.
    // Первые две ячейки — кнопки «камера» и «галерея».
    const controlsCount = 2;
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(8.0),
      // Колонки считаются от ширины окна: на телефоне (~390 px) остаётся 3, на
      // планшете и десктопе плитки сохраняют размер ~180 px и квадратную форму.
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: galleryTileMaxExtent),
      itemCount: list.length + controlsCount,
      itemBuilder: (context, index) {
        if (index == 0) {
          return _GalleryItemWidget(
            Icon(Icons.add_a_photo_outlined, size: 48.0, color: Theme.of(context).colorScheme.primary),
            onPressed: () => cubit.addPhoto(ImageSource.camera, edit: (b) => openPhotoEditor(context, b)),
          );
        }
        if (index == 1) {
          return _GalleryItemWidget(
            Icon(Icons.photo_library_outlined, size: 48.0, color: Theme.of(context).colorScheme.primary),
            onPressed: () => cubit.addPhoto(ImageSource.gallery, edit: (b) => openPhotoEditor(context, b)),
          );
        }
        final e = list[index - controlsCount];
        return _GalleryItemWidget(
          e.widget,
          onPressed: () => cubit.chooseItem(e),
          isChoosed: e.isChoosed,
          // Править можно фото с исходными байтами (с устройства) и уже
          // загруженные сетевые (оригинал докачивается в editPhoto). Пресеты
          // (assetPath) не редактируем.
          onEdit: (e.bytes != null || e.network != null)
              ? () => cubit.editPhoto(e, edit: (b) => openPhotoEditor(context, b))
              : null,
        );
      },
    );
  }

  Future<void> _onSubmit() async {
    final cubit = context.read<PhotoGalleryCubit>();
    if (cubit.choosedCount > _maxCountImages) {
      final ctx = _scaffoldKey.currentContext ?? context;
      ScaffoldMessenger.of(
        ctx,
      ).showSnackBar(SnackBar(content: Text('${LocaleKeys.animalMaxImagesCountIs.tr()} $_maxCountImages')));
      return;
    }
    final navigator = Navigator.of(context);
    final success = await cubit.submit();
    if (success) navigator.pop(true);
  }
}
