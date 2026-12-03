import 'dart:async';
import 'package:util/util.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:shell/navigation/app_router.dart';
import 'package:shell/presentation/root_screen.dart';
import 'package:app_services/app_services.dart';
import 'package:shell/presentation/common/sort/sort_preset.dart';
import 'package:shell/presentation/main/cubit/main_cubit.dart';
import 'package:shell/presentation/main/cubit/main_state.dart';
import 'package:prescriptions/prescriptions.dart'
    show Prescription, PrescriptionCardWidget, PrescriptionExecutionToday, PrescriptionRepository;
import 'package:localization/localization.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:easy_localization/easy_localization.dart';

/// The «Today» tab. Dependencies come from the route builder: [repository] feeds
/// [MainCubit], [debugService] opens the debug screen on a long press of the menu.
class MainScreen extends StatelessWidget {
  const MainScreen({required this.repository, required this.debugService, super.key});

  final PrescriptionRepository repository;
  final DebugService debugService;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => MainCubit(repository),
      child: _MainView(debugService: debugService),
    );
  }
}

class _MainView extends StatefulWidget {
  const _MainView({required this.debugService});

  final DebugService debugService;

  @override
  State<_MainView> createState() => _MainViewState();
}

class _MainViewState extends State<_MainView> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  final _searchController = TextEditingController();
  late bool _isSmallScreen;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isSmallScreen = MediaQuery.of(context).size.width <= 340.0;
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChange);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChange);
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChange() {
    context.read<MainCubit>().onSearchChanged(_searchController.text);
  }

  /// Выйти из режима поиска: очистить поле без повторного запроса и переключить
  /// режим — cubit сам перезагрузит список без фильтра.
  void _exitSearch() {
    _searchController.removeListener(_onSearchChange);
    _searchController.clear();
    _searchController.addListener(_onSearchChange);
    context.read<MainCubit>().toggleSearch();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MainCubit, MainState>(
      builder: (context, state) {
        return ListScreenShortcuts(
          onSearch: state.isSearchActive ? null : () => context.read<MainCubit>().toggleSearch(),
          onEscape: state.isSearchActive ? _exitSearch : null,
          onCreate: () => _onFabPressed(context),
          onRefresh: () => context.read<MainCubit>().loadExecutions(),
          child: Scaffold(
            key: scaffoldKey,
            backgroundColor: Theme.of(context).colorScheme.surface,
            appBar: AppBar(
              backgroundColor: Theme.of(context).colorScheme.surface,
              shadowColor: Colors.transparent,
              leading: state.isSearchActive
                  ? IconButton(
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: _exitSearch,
                      icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).colorScheme.primary),
                    )
                  : Builder(
                      builder: (context) {
                        return GestureDetector(
                          onTap: RootDrawerProvider.of(context)?.openDrawer,
                          onLongPress: () => _openDebug(context),
                          child: Icon(Icons.menu, color: Theme.of(context).colorScheme.primary),
                        );
                      },
                    ),
              title: _buildTitle(state),
              actions: _buildAppBarActions(state),
              centerTitle: true,
            ),
            floatingActionButton: _buidFab(context),
            body: _buildBody(state),
          ),
        );
      },
    );
  }

  Widget _buidFab(BuildContext context) {
    return FloatingActionButton(
      heroTag: 'MainFab',
      mini: _isSmallScreen,
      onPressed: () => _onFabPressed(context),
      backgroundColor: Theme.of(context).colorScheme.primary,
      child: Icon(Icons.add, color: Theme.of(context).colorScheme.onPrimary),
    );
  }

  List<Widget> _buildAppBarActions(MainState state) {
    return [
      if (!state.isSearchActive)
        Padding(
          padding: const EdgeInsets.only(right: 16.0),
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).searchFieldLabel,
            onPressed: () => context.read<MainCubit>().toggleSearch(),
            icon: Icon(Icons.search, color: Theme.of(context).colorScheme.primary),
          ),
        ),
    ];
  }

  Widget _buildBody(MainState state) {
    return Column(
      children: [
        SortChipsBar(
          presets: kTodaySortPresets,
          activeId: state.activeSort.id,
          onSelected: (preset) => context.read<MainCubit>().onSortChanged(preset),
        ),
        Expanded(
          child: DataStateBuilder<List<PrescriptionExecutionToday>?>(
            state: state.data,
            loader: (_) => const ScreenLoader(height: 104.0),
            builder: (_, data) => _MainScreenContent(
              data,
              isSearching: state.searchRequest.isNotEmpty,
              pullToRefresh: context.read<MainCubit>().loadExecutions,
            ),
            // A failed load used to leave the tab blank, with no way to retry.
            errorBuilder: (_, _) => Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 24.0),
                child: ErrorStubWidget(
                  onPressed: () => unawaited(context.read<MainCubit>().loadExecutions()),
                  image: Assets.icon.errorStub.svg(height: 120.0),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTitle(MainState state) {
    return state.isSearchActive
        ? SizedBox(
            height: 40.0,
            child: TextField(
              autofocus: true,
              controller: _searchController,
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                isDense: true,
                hintText: LocaleKeys.commonSearch.tr(),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                prefixIcon: Icon(Icons.search, size: 20.0, color: Theme.of(context).colorScheme.primary),
                prefixIconConstraints: const BoxConstraints(minWidth: 40.0, minHeight: 40.0),
                suffixIcon: IconButton(
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 36.0, minHeight: 40.0),
                  style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
                  onPressed: _searchController.clear,
                  icon: Icon(Icons.close, size: 18.0, color: Theme.of(context).colorScheme.primary),
                ),
                suffixIconConstraints: const BoxConstraints(minWidth: 36.0, minHeight: 40.0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(20.0)),
              ),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurface),
            ),
          )
        : Text(LocaleKeys.mainTitle.tr());
  }

  void _openDebug(BuildContext context) {
    widget.debugService.openDebugScreen();
  }

  void _onFabPressed(BuildContext context) {
    final cubit = context.read<MainCubit>();
    unawaited(
      context.push<Prescription>(AppRoutes.prescriptionEdit).then((value) {
        if (value != null) unawaited(cubit.loadExecutions());
      }),
    );
  }
}

class _MainScreenContent extends StatelessWidget {
  const _MainScreenContent(this.data, {required this.isSearching, required this.pullToRefresh});

  final List<PrescriptionExecutionToday>? data;
  final bool isSearching;
  final Future<void> Function() pullToRefresh;

  @override
  Widget build(BuildContext context) {
    return (data?.isEmpty ?? true) ? _buildEmptyState(context) : _buildList(context);
  }

  Widget _buildList(BuildContext context) {
    final items = data ?? const <PrescriptionExecutionToday>[];
    return RefreshIndicator(
      onRefresh: pullToRefresh,
      child: LayoutBuilder(
        builder: (_, constraints) {
          final columns = AdaptiveColumns.forWidth(constraints.maxWidth);
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 40.0),
            itemBuilder: (_, row) => AdaptiveCardRow(
              columns: columns,
              children: [
                for (final item in items.skip(row * columns).take(columns))
                  PrescriptionCardWidget(item, onEditedPrescription: () => _onEditPrescriptionPressed(context, item)),
              ],
            ),
            itemCount: AdaptiveColumns.rowCount(items.length, columns),
            separatorBuilder: (_, _) => const SizedBox(height: 16.0),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return LayoutBuilder(
      builder: (_, cons) {
        return RefreshIndicator(
          onRefresh: pullToRefresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: cons.maxHeight,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [Assets.common.emptyState.svg()]),
                    Text(
                      isSearching ? LocaleKeys.commonNotFound.tr() : LocaleKeys.mainEmptyState.tr(),
                      style: context.appTextStyles.emptyState,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _onEditPrescriptionPressed(BuildContext context, PrescriptionExecutionToday item) async {
    final result = await context.push<Prescription>("${AppRoutes.prescriptionEdit}?id=${item.prescription.id}");
    if (result != null) await pullToRefresh();
  }
}
