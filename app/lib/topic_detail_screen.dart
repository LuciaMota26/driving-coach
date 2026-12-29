import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'focus_ring.dart';
import 'progress_controller.dart';
import 'progress_widgets.dart';
import 'syllabus_catalog.dart';
import 'theme_menu.dart';
import 'topic_detail.dart';
import 'learning_blocks.dart';

class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({
    super.key,
    required this.topic,
    this.readAsset,
    this.progressController,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final SyllabusTopic topic;
  final Future<String> Function()? readAsset;
  final ProgressController? progressController;
  final ValueListenable<ThemeMode> themeMode;
  final ValueChanged<ThemeMode> onThemeModeSelected;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  late final Future<TopicDetail> _detailFuture;
  final FocusNode _backFocusNode = FocusNode(debugLabel: 'Topic detail back');
  final FocusNode _contentFocusNode = FocusNode(
    debugLabel: 'Topic detail content',
  );
  final ScrollController _scrollController = ScrollController(
    debugLabel: 'Topic detail scroll',
  );

  @override
  void initState() {
    super.initState();
    _detailFuture = loadTopicDetail(
      widget.readAsset ?? () => readTopicDetailAsset(topicId: widget.topic.id),
      expectedTopicId: widget.topic.id,
    );
  }

  @override
  void dispose() {
    _backFocusNode.dispose();
    _contentFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String backTooltip = MaterialLocalizations.of(context)
        .backButtonTooltip;
    return PrimaryScrollController(
      controller: _scrollController,
      child: Scaffold(
        appBar: AppBar(
          leading: FocusRing(
            focusNode: _backFocusNode,
            child: IconButton(
              focusNode: _backFocusNode,
              tooltip: backTooltip,
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icon(Icons.arrow_back, semanticLabel: backTooltip),
            ),
          ),
          title: Text('Tema ${widget.topic.id}'),
          actions: <Widget>[
            ThemeMenu(
              themeMode: widget.themeMode,
              onThemeModeSelected: widget.onThemeModeSelected,
            ),
          ],
        ),
        body: FutureBuilder<TopicDetail>(
          future: _detailFuture,
          builder: (BuildContext context, AsyncSnapshot<TopicDetail> snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _TopicDetailPending();
            }
            if (snapshot.hasError || snapshot.data == null) {
              return const _TopicDetailError();
            }
            return Focus(
              focusNode: _contentFocusNode,
              autofocus: true,
              includeSemantics: false,
              child: _TopicDetailContent(
                topic: widget.topic,
                detail: snapshot.data!,
                controller: _scrollController,
                progressController: widget.progressController,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TopicDetailPending extends StatelessWidget {
  const _TopicDetailPending();

  static const String status = 'Cargando tema…';

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DrivingCoachSpacing.narrowGutter,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(
              liveRegion: true,
              child: const CircularProgressIndicator(semanticsLabel: status),
            ),
            const SizedBox(height: 16),
            ExcludeSemantics(
              child: Text(
                status,
                textAlign: TextAlign.center,
                style: tokens.bodyStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicDetailError extends StatelessWidget {
  const _TopicDetailError();

  static const String message = 'No se pudo cargar el tema.';

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DrivingCoachSpacing.narrowGutter,
          vertical: DrivingCoachSpacing.pageVerticalPadding,
        ),
        child: Semantics(
          container: true,
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: tokens.errorStyle,
          ),
        ),
      ),
    );
  }
}

class _TopicDetailContent extends StatefulWidget {
  const _TopicDetailContent({
    required this.topic,
    required this.detail,
    required this.controller,
    this.progressController,
  });

  final SyllabusTopic topic;
  final TopicDetail detail;
  final ScrollController controller;
  final ProgressController? progressController;

  @override
  State<_TopicDetailContent> createState() => _TopicDetailContentState();
}

class _TopicDetailContentState extends State<_TopicDetailContent> {
  int _selection = -1;

  String _title(int index) =>
      index == -1 ? 'Resumen' : widget.detail.sections[index].heading;

  void _select(int index) {
    if (index == _selection) return;
    if (widget.controller.hasClients) widget.controller.jumpTo(0);
    setState(() => _selection = index);
  }

  Widget _navigationItem(
    BuildContext context,
    int index,
    ValueChanged<int> select,
  ) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final selected = _selection == index;
    final radius = BorderRadius.circular(12);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Semantics(
        selected: selected,
        button: true,
        child: Material(
          color: selected ? scheme.secondaryContainer : Colors.transparent,
          borderRadius: radius,
          child: InkWell(
            key: ValueKey('topic-section-$index'),
            onTap: () => select(index),
            borderRadius: radius,
            focusColor: tokens.controlHover,
            hoverColor: tokens.controlHover,
            highlightColor: tokens.controlPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  if (selected) ...[
                    Icon(
                      Icons.check,
                      size: 18,
                      color: scheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      _title(index),
                      style: tokens.bodyStyle.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: selected
                            ? scheme.onSecondaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showSections() async {
    final selection = await showDialog<int>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Contenido'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (
                var index = -1;
                index < widget.detail.sections.length;
                index++
              )
                _navigationItem(
                  context,
                  index,
                  (value) => Navigator.pop(context, value),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
    if (mounted && selection != null) _select(selection);
  }

  Widget _sidebar(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    return SizedBox(
      width: 260,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                child: Text('Contenido', style: tokens.sectionHeadingStyle),
              ),
              Expanded(
                child: ListView(
                  key: const ValueKey('topic-sidebar'),
                  primary: false,
                  children: [
                    for (
                      var index = -1;
                      index < widget.detail.sections.length;
                      index++
                    )
                      _navigationItem(context, index, _select),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sourceNote(BuildContext context, Iterable<String> ids) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final references = widget.detail.sources.where(
      (source) => ids.contains(source.id),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Fuentes', style: tokens.sectionLabelStyle),
        const SizedBox(height: 8),
        for (final source in references)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              '${source.citation}\n'
              '${source.editionDate == null ? '' : 'Edición: ${source.editionDate} · '}'
              'Revisión: ${source.reviewDate}',
              style: tokens.sectionLabelStyle,
            ),
          ),
      ],
    );
  }

  Widget _content(BuildContext context, bool wide) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final section = _selection == -1
        ? null
        : widget.detail.sections[_selection];
    return SingleChildScrollView(
      key: const ValueKey('topic-reading-scroll'),
      controller: widget.controller,
      padding: const EdgeInsets.only(bottom: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(widget.topic.title, style: tokens.pageTitleStyle),
              ),
              const SizedBox(height: 12),
              if (widget.progressController != null) ...[
                TopicMastery(
                  key: const ValueKey('topic-mastery'),
                  progress: widget.progressController!,
                  detail: widget.detail,
                ),
                const SizedBox(height: 16),
              ],
              if (!wide) ...[
                OutlinedButton(
                  key: const ValueKey('topic-section-selector'),
                  onPressed: _showSections,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _title(_selection),
                            style: tokens.bodyStyle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.expand_more),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Semantics(
                header: true,
                child: Text(
                  _title(_selection),
                  style: tokens.sectionHeadingStyle,
                ),
              ),
              const SizedBox(height: 16),
              if (section == null) ...[
                Text(widget.detail.overview, style: tokens.bodyStyle),
                for (
                  var index = 0;
                  index < widget.detail.overviewBlocks.length;
                  index++
                ) ...[
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: LearningBlockView(
                        key: ValueKey('overview-$index'),
                        block: widget.detail.overviewBlocks[index],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                _sourceNote(context, widget.detail.overviewSourceIds),
              ] else ...[
                for (final concept in section.concepts) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final heading = Semantics(
                                header: true,
                                child: Text(
                                  concept.heading,
                                  style: tokens.sectionHeadingStyle,
                                ),
                              );
                              final progress = widget.progressController;
                              if (progress == null) return heading;
                              final control = ConceptAssessmentControl(
                                progress: progress,
                                conceptKey: (
                                  topicId: widget.topic.id,
                                  conceptId: concept.id,
                                ),
                                heading: concept.heading,
                              );
                              if (constraints.maxWidth >= 500) {
                                return Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(child: heading),
                                    const SizedBox(width: 12),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 240,
                                      ),
                                      child: control,
                                    ),
                                  ],
                                );
                              }
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  heading,
                                  const SizedBox(height: 8),
                                  control,
                                ],
                              );
                            },
                          ),
                          for (
                            var index = 0;
                            index < concept.blocks.length;
                            index++
                          ) ...[
                            const SizedBox(height: 14),
                            LearningBlockView(
                              key: ValueKey(
                                '${section.id}/${concept.id}/$index',
                              ),
                              block: concept.blocks[index],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                _sourceNote(
                  context,
                  section.concepts
                      .expand((concept) => concept.sourceIds)
                      .toSet(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1320),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                wide ? 24 : 16,
                20,
                wide ? 24 : 16,
                0,
              ),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sidebar(context),
                        const SizedBox(width: 24),
                        Expanded(child: _content(context, true)),
                      ],
                    )
                  : _content(context, false),
            ),
          ),
        );
      },
    );
  }
}
