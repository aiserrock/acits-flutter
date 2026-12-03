import 'dart:async';
import 'package:localization/localization.dart';

import 'package:util/util.dart';
import 'package:ui_kit/ui_kit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lottie/lottie.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:personal/domain/domain.dart';
import 'package:personal/presentation/presentation.dart';

class CommentListWidget extends StatelessWidget {
  const CommentListWidget(
    this.animalId, {
    required this.repository,
    required this.router,
    required this.fileOpener,
    this.scrollController,
    this.onCreateCommentStream,
    super.key,
  });

  final int animalId;
  final CommentsRepository repository;
  final PersonalRouterService router;
  final CommentFileOpener fileOpener;
  final ScrollController? scrollController;
  final StreamController<AnimalNote>? onCreateCommentStream;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => CommentListCubit(
        repository: repository,
        animalId: animalId,
        onCreateCommentStream: onCreateCommentStream?.stream,
      ),
      child: _CommentListView(
        animalId: animalId,
        router: router,
        fileOpener: fileOpener,
        scrollController: scrollController,
      ),
    );
  }
}

class _CommentListView extends StatefulWidget {
  const _CommentListView({
    required this.animalId,
    required this.router,
    required this.fileOpener,
    this.scrollController,
  });

  final int animalId;
  final PersonalRouterService router;
  final CommentFileOpener fileOpener;
  final ScrollController? scrollController;

  @override
  State<_CommentListView> createState() => _CommentListViewState();
}

class _CommentListViewState extends State<_CommentListView> {
  late final ScrollController _scrollController;
  bool _ownsScrollController = false;

  @override
  void initState() {
    super.initState();
    _ownsScrollController = widget.scrollController == null;
    _scrollController = widget.scrollController ?? ScrollController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    if (_ownsScrollController) _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CommentListCubit, CommentListState>(
      builder: (_, state) {
        return DataStateBuilder<List<AnimalNote>>(
          state: state.data,
          loader: (_) => const SliverToBoxAdapter(child: SizedBox(height: 240.0, child: LoaderHolderWidget())),
          errorBuilder: (_, _) => SliverToBoxAdapter(
            child: SizedBox(
              height: 240.0,
              child: ErrorHolderWidget(onPressed: () => context.read<CommentListCubit>().init()),
            ),
          ),
          builder: (_, comments) => _buildList(state, comments),
        );
      },
    );
  }

  Widget _buildList(CommentListState state, List<AnimalNote> comments) {
    // Список уже отсортирован в cubit (source of truth). Здесь — ленивый
    // builder-делегат: строятся только видимые элементы, а не весь список на
    // каждый ребилд. Последние два индекса — paging-лоадер и нижний отступ.
    final itemCount = comments.length + 2;
    return SliverList(
      delegate: SliverChildBuilderDelegate((context, index) {
        if (index < comments.length) {
          final comment = comments[index];
          return _CommentItem(
            key: ValueKey(comment.id),
            comment: comment,
            onUrlPressed: _onUrlPressed,
            onFilePressed: (file) => _onFilePressed(file).catchError((_) {
              _onError(LocaleKeys.commonErrorStubMsg.tr());
            }),
            onMorePressed: comment.isUserCanEditOrDelete ?? false ? (ctx) => _onMorePressed(ctx, comment) : null,
          );
        }
        if (index == comments.length) return _buildPagingLoader(state);
        return const SizedBox(height: 64.0);
      }, childCount: itemCount),
    );
  }

  Widget _buildPagingLoader(CommentListState state) {
    return DataStateBuilder<Object?>(
      state: state.page,
      loader: (_) => SizedBox(height: 64.0, child: Center(child: LottieBuilder.asset(PersonalLottieRes.dogLoading))),
      errorBuilder: (_, _) => SizedBox(
        height: 64.0,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Expanded(child: LottieBuilder.asset(PersonalLottieRes.crashScratch)),
              Expanded(
                child: PrimaryButton(
                  onPressed: () => context.read<CommentListCubit>().loadNextPage(),
                  child: Text(LocaleKeys.commonReloadBtn.tr()),
                ),
              ),
            ],
          ),
        ),
      ),
      builder: (_, _) => const SizedBox(),
    );
  }

  void _onMorePressed(BuildContext context, AnimalNote comment) {
    final cubit = context.read<CommentListCubit>();
    final actions = bsSelectorActions(context, <Widget, dynamic Function()>{
      Text(
        LocaleKeys.commonEdit.tr(),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
      ): () async {
        // Навигатор берём до await: после возврата с экрана редактирования
        // элемент списка мог пересоздаться, а шторку закрыть всё равно нужно.
        final navigator = Navigator.of(context);
        final result = await widget.router.openCommentEdit(widget.animalId, comment: comment);
        if (result != null) cubit.onCommentEdited(result);
        if (navigator.mounted) navigator.pop();
      },
      Text(
        LocaleKeys.commonDelete.tr(),
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.error),
      ): () {
        unawaited(_deleteComment(context, comment));
        Navigator.of(context).pop();
      },
    });

    showModalBottomSheet<void>(backgroundColor: Colors.transparent, context: context, builder: (ctx) => actions);
  }

  Future<void> _deleteComment(BuildContext context, AnimalNote comment) async {
    final messenger = ScaffoldMessenger.of(context);
    final success = await context.read<CommentListCubit>().deleteComment(comment);
    if (!success) {
      messenger.showSnackBar(SnackBar(content: Text(LocaleKeys.commentDeletingFail.tr())));
    }
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent) {
      unawaited(context.read<CommentListCubit>().loadNextPage());
    }
  }

  Future<void> _onFilePressed(AnimalNoteFile file) async {
    final url = file.file;
    final fileName = file.filename;

    // На web нет доступа к файловой системе (path_provider) и open_filex —
    // открываем файл по URL, браузер сам скачает/покажет.
    if (kIsWeb) {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      return;
    }

    final localFile = await () async {
      try {
        return await widget.fileOpener.loadFile(url, fileName);
      } catch (_) {
        return null;
      }
    }();
    if (localFile == null) {
      _onError(LocaleKeys.commentDeletingFail.tr());
      return;
    }

    final openResult = await OpenFilex.open(localFile.absolute.path);
    String errorMsg = '';
    switch (openResult.type) {
      case ResultType.noAppToOpen:
        errorMsg = LocaleKeys.commonNoAppToOpenFileMsg.tr();
        break;
      case ResultType.error:
        errorMsg = LocaleKeys.commonErrorTryAgainMessage.tr();
        break;
      default:
    }
    if (errorMsg.isNotEmpty) _onError(errorMsg);
  }

  Future<void> _onUrlPressed(String url) async {
    // url_launcher вместо flutter_web_browser (нет web-поддержки).
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _onError(String? msg) {
    if (msg == null || msg.isEmpty || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }
}

/// Одна карточка комментария. Выделена в отдельный StatefulWidget, чтобы владеть
/// [TapGestureRecognizer] для URL-ссылок и корректно их dispose(): раньше
/// recognizer'ы создавались в build() на каждый ребилд и никогда не
/// освобождались — утечка при скролле длинного списка.
class _CommentItem extends StatefulWidget {
  const _CommentItem({
    required this.comment,
    required this.onUrlPressed,
    required this.onFilePressed,
    required this.onMorePressed,
    super.key,
  });

  final AnimalNote comment;
  final Future<void> Function(String url) onUrlPressed;
  final void Function(AnimalNoteFile file) onFilePressed;
  final void Function(BuildContext context)? onMorePressed;

  @override
  State<_CommentItem> createState() => _CommentItemState();
}

class _CommentItemState extends State<_CommentItem> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }

  List<TextSpan> _buildContentSpans() {
    // Пересоздаём recognizer'ы под текущий контент (пересобирается на каждый
    // build этого элемента, но элемент лениво строится только когда виден).
    _disposeRecognizers();
    return TextUrlWrapper.fromString(widget.comment.content).map<TextSpan>((item) {
      TapGestureRecognizer? recognizer;
      if (item.isUrl) {
        recognizer = TapGestureRecognizer()..onTap = () => widget.onUrlPressed(item.value);
        _recognizers.add(recognizer);
      }
      return TextSpan(
        text: item.value,
        style: item.isUrl
            ? Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                decoration: TextDecoration.underline,
              )
            : null,
        recognizer: recognizer,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final comment = widget.comment;
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
            child: Container(
              padding: const EdgeInsets.all(8.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8.0),
                  topRight: Radius.circular(8.0),
                  bottomLeft: Radius.circular(8.0),
                ),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 4.0)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _buildContent(comment),
                  if (comment.files?.isNotEmpty ?? false) _buildFileList(comment),
                  const SizedBox(height: 8.0),
                  _buildCaption(comment),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContent(AnimalNote comment) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(child: Text.rich(TextSpan(children: _buildContentSpans()))),
        if (widget.onMorePressed != null)
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: CupertinoButton(
              onPressed: () => widget.onMorePressed!(context),
              padding: EdgeInsets.zero,
              minimumSize: Size.zero,
              child: Icon(Icons.more_vert, color: Theme.of(context).colorScheme.primary),
            ),
          ),
      ],
    );
  }

  Widget _buildFileList(AnimalNote comment) {
    return Column(
      children:
          comment.files
              ?.map<Widget>(
                (file) => CupertinoButton(
                  padding: const EdgeInsets.only(top: 8.0),
                  onPressed: () => widget.onFilePressed(file),
                  child: Text(
                    file.filename,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              )
              .toList() ??
          [],
    );
  }

  Widget _buildCaption(AnimalNote comment) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(text: comment.updatedAt?.toDateTimeHuman ?? '', style: Theme.of(context).textTheme.bodySmall),
          TextSpan(text: ',  ', style: Theme.of(context).textTheme.bodySmall),
          TextSpan(text: comment.updatedBy ?? '', style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
