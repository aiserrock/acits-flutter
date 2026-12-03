import 'dart:async';
import 'dart:math';
import 'package:animals/animals.dart';
import 'package:media/media.dart' show DocKind;
import 'package:ui_kit/ui_kit.dart' show AppColorsX, AppTheme, ContentWidth;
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
import 'package:shell/presentation/animal_detail/animal_detail_test_keys.dart';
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
part 'animal_detail_header.dart';
part 'animal_detail_stub.dart';
part 'animal_detail_tabs.dart';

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
    unawaited(_onCreateCommentStream.close());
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

  void _selectTab(int? index) {
    setState(() {
      if (index != null) _currentTab = index;
    });
    proceedOnNextFrame(_onScroll);
  }

  void _onPhotoPressed(BuildContext context, Animal animal) {
    unawaited(
      context.push(AppRoutes.photoGalleryPath(animal.id)).then((value) {
        if (value is bool && value) unawaited(_cubit.loadAnimal());
      }),
    );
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
      unawaited(
        context.push<AnimalNote>(AppRoutes.commentEditPath(widget.id)).then((value) {
          if (value != null) {
            _onCreateCommentStream.add(value);
          }
        }),
      );
    }
    if (_currentTab == 1) {
      // extra→URL: preset-животное передаётся id-ом в query (сериализуемо), а не
      // объектом AnimalRead в extra. Экран назначений подгрузит AnimalRead сам
      // (см. PrescriptionEditCubit.initAnimalId) — chopper-фича не тронута.
      unawaited(
        context.push<Prescription>(AppRoutes.prescriptionEditForAnimalPath(widget.id)).then((value) {
          if (value != null) {
            unawaited(_prescriptionsCubit.reloadPrescriptions());
          }
        }),
      );
    }
  }
}
