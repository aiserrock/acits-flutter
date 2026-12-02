import 'dart:async';
import 'dart:math';
import 'package:animals/animals.dart';
import 'package:media/media.dart' show DocKind;
import 'package:ui_kit/ui_kit.dart' show AppTheme, ContentWidth;
import 'package:personal/personal.dart'
    show AnimalNote, CommentFileOpener, CommentListWidget, CommentsRepository, PersonalRouterService;
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:ui_kit/ui_kit.dart'
    show DefaultAppBar, DefaultIconButton, ErrorHolderWidget, LoaderHolderWidget, Skeleton;

import 'package:shell/navigation/app_router.dart';
import 'package:shell/src/shell_exports.dart';
import 'package:shell/presentation/animal_detail/animal_content_card.dart';
import 'package:prescriptions/prescriptions.dart'
    show
        AnimalPrescriptionCard,
        AnimalPrescriptionsCubit,
        AnimalPrescriptionsState,
        Prescription,
        PrescriptionRepository;
import 'package:shell/widget/shimmer_network_image.dart';
import 'package:shell/widget/error_stub.dart';

part 'animal_common_info.dart';
part 'animal_prescriptions.dart';
part 'animal_curator.dart';
part 'animal_applicant.dart';
part 'animal_detail_stub.dart';

final _dateFormatter = DateFormat('dd.MM.yyyy');
const _expandedHeight = 408.0;
const _collapsedHeight = 235.0;

/// Ход схлопывания шапки: на столько нужно проскроллить, чтобы аватар полностью
/// «доехал» из большого фото в кружок (см. [_onScroll] / [_titleOpacity]).
const _collapseDelta = _expandedHeight - _collapsedHeight;

/// Бренд-акцент (#6776E0) для активной иконки сегмент-переключателя. Фиксированный,
/// а не `colorScheme.primary`: в тёмной теме primary бледнеет до #9DA7F1 и почти
/// не читается на белом thumb. Насыщенный акцент контрастен на белом в обеих темах.
const _kBrandAccent = AppTheme.brand;

class AnimalDetailScreen extends StatelessWidget {
  const AnimalDetailScreen({
    required this.id,
    required this.animalRepository,
    required this.shelterProvider,
    required this.prescriptionRepository,
    required this.commentsRepository,
    required this.personalRouter,
    required this.commentFileOpener,
    required this.statusLabels,
    super.key,
  });

  final int id;
  final AnimalRepository animalRepository;
  final CurrentShelterProvider shelterProvider;
  final PrescriptionRepository prescriptionRepository;
  final CommentsRepository commentsRepository;
  final PersonalRouterService personalRouter;
  final CommentFileOpener commentFileOpener;
  final AnimalStatusLabels statusLabels;

  @override
  Widget build(BuildContext context) {
    // Животное грузится модульным cubit'ом (богатая сущность через репозиторий,
    // Result — без DTO). Назначения — отдельная фича со своим репозиторием
    // (тоже Result); её cubit живёт в модуле prescriptions и провайдится здесь.
    // См. animal_prescriptions_cubit.dart.
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AnimalDetailCubit(animalRepository, shelterProvider, id: id)),
        BlocProvider(create: (_) => AnimalPrescriptionsCubit(prescriptionRepository, animalId: id)),
      ],
      child: _AnimalDetailView(
        id: id,
        commentsRepository: commentsRepository,
        personalRouter: personalRouter,
        commentFileOpener: commentFileOpener,
        statusLabels: statusLabels,
      ),
    );
  }
}

class _AnimalDetailView extends StatefulWidget {
  const _AnimalDetailView({
    required this.id,
    required this.commentsRepository,
    required this.personalRouter,
    required this.commentFileOpener,
    required this.statusLabels,
  });

  final int id;
  final CommentsRepository commentsRepository;
  final PersonalRouterService personalRouter;
  final CommentFileOpener commentFileOpener;
  final AnimalStatusLabels statusLabels;

  @override
  State<_AnimalDetailView> createState() => _AnimalDetailViewState();
}

class _AnimalDetailViewState extends State<_AnimalDetailView> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final _scrollController = ScrollController();
  final _imagePageController = PageController();

  final _onCreateCommentStream = StreamController<AnimalNote>.broadcast();

  late bool _isSmallScreen;
  int _currentTab = 0;

  /// Прозрачность заголовка в схлопнутом состоянии. ValueNotifier (а не поле в
  /// setState) — чтобы скролл перестраивал ТОЛЬКО ValueListenableBuilder вокруг
  /// Opacity, а не весь экран (Scaffold+PageView+картинки). На web это ключевое:
  /// setState на каждый скролл-тик ронял FPS.
  final _titleOpacity = ValueNotifier<double>(.0);

  AnimalDetailCubit get _cubit => context.read<AnimalDetailCubit>();
  AnimalPrescriptionsCubit get _prescriptionsCubit => context.read<AnimalPrescriptionsCubit>();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isSmallScreen = MediaQuery.of(context).size.width <= 340.0;
  }

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _imagePageController.dispose();
    _onCreateCommentStream.close();
    _titleOpacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: scaffoldKey,
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: ContentWidth(maxWidth: ContentWidth.reading, child: _buildBody()),
      floatingActionButton: _buildFab(),
    );
  }

  FloatingActionButton? _buildFab() {
    return (_currentTab == 1 || _currentTab == 4)
        ? FloatingActionButton(
            mini: _isSmallScreen,
            backgroundColor: Theme.of(context).colorScheme.primary,
            onPressed: () => _onFabPressed(context),
            child: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimary),
          )
        : null;
  }

  Widget _buildBody() {
    return BlocBuilder<AnimalDetailCubit, DataState<Animal>>(
      builder: (context, state) {
        return DataStateBuilder<Animal>(
          state: state,
          builder: _buildContent,
          errorBuilder: (_, error) => _AnimalDetailStub(error: error, onRefresh: _cubit.loadAnimal),
          loader: (_) => _AnimalDetailStub(onRefresh: _cubit.loadAnimal),
        );
      },
    );
  }

  Widget _buildContent(BuildContext context, Animal animal) {
    return RefreshIndicator(
      onRefresh: _cubit.loadAnimal,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildHeader(context, animal),
          _buildPage(context, (_currentTab + 1) * 5, animal),
          _buildScrollExtentFiller(),
        ],
      ),
    );
  }

  /// Невидимый добор высоты внизу списка: гарантирует, что прокручиваемого
  /// экстента ХВАТАЕТ на полное схлопывание шапки (ход [_collapseDelta]) даже на
  /// коротких вкладках (Куратор/Заявитель — одна карточка). Без него на коротком
  /// контенте `_scrollController.offset` не достигает delta, `_titleOpacity`
  /// застревает на промежуточном значении → большое фото не уходит, аватар в
  /// кружке проявлен наполовину и наложен сверху.
  ///
  /// Высота добора = сколько не хватает, чтобы `maxScrollExtent >= _collapseDelta`:
  ///   spacer = max(0, _collapseDelta + viewport − precedingScrollExtent)
  /// где precedingScrollExtent — прокручиваемая высота шапки+контента. На длинных
  /// вкладках precedingScrollExtent велик → spacer = 0 (пустоты снизу нет).
  Widget _buildScrollExtentFiller() {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final fill = max(.0, _collapseDelta + constraints.viewportMainAxisExtent - constraints.precedingScrollExtent);
        return SliverToBoxAdapter(child: SizedBox(height: fill));
      },
    );
  }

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
                      Text(
                        animal.name,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 24.0),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        animal.id.toString(),
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: context.appColors.textSecondary, fontSize: 16.0),
                      ),
                    ],
                  ),
                ],
              ),
              builder: (context, opacity, child) {
                return Opacity(opacity: Curves.easeInOutExpo.transform(opacity), child: child);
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
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(fontSize: 24.0, color: Theme.of(context).colorScheme.onPrimary),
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
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontSize: 16.0, color: Theme.of(context).colorScheme.onPrimary),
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
                context.push(
                  AppRoutes.docViewerPath(
                    DocKind.animalCard,
                    widget.id,
                    title: '${LocaleKeys.mainAnimal.tr()} ${widget.id}',
                    fileName: 'animal_${widget.id}.pdf',
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(BuildContext context, int count, Animal animal) {
    switch (_currentTab) {
      case 0:
        return _buildCommonInfoPage(context, animal, widget.statusLabels);
      case 1:
        return _buildPrescriptionsPage();
      case 2:
        return _buildCuratorPage(context, animal);
      case 3:
        return _buildApplicantPage(context, animal);
      default:
        return CommentListWidget(
          animal.id,
          repository: widget.commentsRepository,
          router: widget.personalRouter,
          fileOpener: widget.commentFileOpener,
          scrollController: _scrollController,
          onCreateCommentStream: _onCreateCommentStream,
        );
    }
  }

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
          onValueChanged: (int? index) {
            setState(() {
              if (index != null) _currentTab = index;
            });
            proceedOnNextFrame(_onScroll);
          },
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
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: icon.svg(height: 28.0, width: 28.0, colorFilter: ColorFilter.mode(color, BlendMode.srcIn)),
    );
  }

  void _onPhotoPressed(BuildContext context, Animal animal) {
    context.push(AppRoutes.photoGalleryPath(animal.id)).then((value) {
      if (value is bool && value) _cubit.loadAnimal();
    });
  }

  void _onScroll() {
    if (_scrollController.hasClients) {
      final scroll = min(_collapseDelta, max(.0, _scrollController.offset));
      // Без setState: обновляем только notifier → перестраивается лишь Opacity.
      _titleOpacity.value = scroll / _collapseDelta;
    }
  }

  void _onFabPressed(BuildContext context) {
    if (_currentTab == 4) {
      context.push<AnimalNote>(AppRoutes.commentEditPath(widget.id)).then((value) {
        if (value != null) {
          _onCreateCommentStream.add(value);
        }
      });
    }
    if (_currentTab == 1) {
      // extra→URL: preset-животное передаётся id-ом в query (сериализуемо), а не
      // объектом AnimalRead в extra. Экран назначений подгрузит AnimalRead сам
      // (см. PrescriptionEditCubit.initAnimalId) — chopper-фича не тронута.
      context.push<Prescription>(AppRoutes.prescriptionEditForAnimalPath(widget.id)).then((value) {
        if (value != null) {
          _prescriptionsCubit.reloadPrescriptions();
        }
      });
    }
  }
}
