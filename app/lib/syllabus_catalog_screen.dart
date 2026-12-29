import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'app_theme.dart';
import 'focus_ring.dart';
import 'progress_controller.dart';
import 'progress_widgets.dart';
import 'syllabus_catalog.dart';
import 'theme_menu.dart';
import 'topic_detail.dart';
import 'topic_detail_screen.dart';

class SyllabusCatalogScreen extends StatefulWidget {
  const SyllabusCatalogScreen({
    super.key,
    this.readAsset,
    this.readTopicAsset,
    this.progressController,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final Future<String> Function()? readAsset;
  final Future<String> Function()? readTopicAsset;
  final ProgressController? progressController;
  final ValueListenable<ThemeMode> themeMode;
  final ValueChanged<ThemeMode> onThemeModeSelected;

  @override
  State<SyllabusCatalogScreen> createState() => _SyllabusCatalogScreenState();
}

class _SyllabusCatalogScreenState extends State<SyllabusCatalogScreen> {
  late final Future<List<SyllabusSection>> _catalogFuture;
  final FocusNode _backFocusNode = FocusNode(debugLabel: 'Catalog back');
  final FocusNode _catalogFocusNode = FocusNode(
    debugLabel: 'Catalog scroll area',
  );
  final Map<int, FocusNode> _topicFocusNodes = {
    for (final id in availableTopicIds)
      id: FocusNode(debugLabel: 'Lesson $id action'),
  };
  final ScrollController _scrollController = ScrollController(
    debugLabel: 'Catalog scroll',
  );

  @override
  void initState() {
    super.initState();
    _catalogFuture = loadSyllabusCatalog(
      widget.readAsset ?? () => readSyllabusCatalogAsset(),
    );
  }

  @override
  void dispose() {
    _backFocusNode.dispose();
    _catalogFocusNode.dispose();
    for (final node in _topicFocusNodes.values) {
      node.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _openTopic(SyllabusTopic topic) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => TopicDetailScreen(
          topic: topic,
          readAsset: widget.readTopicAsset,
          progressController: widget.progressController,
          themeMode: widget.themeMode,
          onThemeModeSelected: widget.onThemeModeSelected,
        ),
      ),
    );
    if (mounted) {
      _topicFocusNodes[topic.id]?.requestFocus();
    }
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
          title: const Text('Temario'),
          actions: <Widget>[
            ThemeMenu(
              themeMode: widget.themeMode,
              onThemeModeSelected: widget.onThemeModeSelected,
            ),
          ],
        ),
        body: FutureBuilder<List<SyllabusSection>>(
          future: _catalogFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _CatalogPending();
            }
            if (snapshot.hasError || snapshot.data == null) {
              return const _CatalogError();
            }
            return Focus(
              focusNode: _catalogFocusNode,
              autofocus: true,
              includeSemantics: false,
              child: _CatalogContent(
                sections: snapshot.data!,
                controller: _scrollController,
                topicFocusNodes: _topicFocusNodes,
                onOpenTopic: _openTopic,
                progressController: widget.progressController,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CatalogPending extends StatelessWidget {
  const _CatalogPending();

  static const String status = 'Cargando temario…';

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

class _CatalogError extends StatelessWidget {
  const _CatalogError();

  static const String message = 'No se pudo cargar el temario.';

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

const String _sampleAvailabilityNotice =
    'El tema 1 ya está disponible para estudiar. '
    'Los demás temas se muestran solo en el índice.';

class _CatalogAvailabilityNotice extends StatelessWidget {
  const _CatalogAvailabilityNotice();

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    return Text(
      availableTopicIds.length == 1
          ? _sampleAvailabilityNotice
          : 'Algunos temas aún están en preparación.',
      style: tokens.bodyStyle,
    );
  }
}

class _CatalogContent extends StatelessWidget {
  const _CatalogContent({
    required this.sections,
    required this.controller,
    required this.topicFocusNodes,
    required this.onOpenTopic,
    this.progressController,
  });

  final List<SyllabusSection> sections;
  final ScrollController controller;
  final Map<int, FocusNode> topicFocusNodes;
  final ValueChanged<SyllabusTopic> onOpenTopic;
  final ProgressController? progressController;

  Widget _sectionCard(int index) {
    return _SectionCard(
      section: sections[index],
      index: index,
      topicFocusNodes: topicFocusNodes,
      onOpenTopic: onOpenTopic,
      progressController: progressController,
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide =
            constraints.maxWidth >= DrivingCoachSpacing.wideLayoutBreakpoint;
        final double gutter = wide
            ? DrivingCoachSpacing.wideGutter
            : DrivingCoachSpacing.narrowGutter;
        final List<Widget> cards = wide
            ? <Widget>[
                _CardRow(first: _sectionCard(0), second: _sectionCard(1)),
                const SizedBox(height: DrivingCoachSpacing.cardGap),
                _CardRow(first: _sectionCard(2), second: _sectionCard(3)),
                const SizedBox(height: DrivingCoachSpacing.cardGap),
                _sectionCard(4),
              ]
            : <Widget>[
                for (
                  var index = 0;
                  index < sections.length;
                  index++
                ) ...<Widget>[
                  if (index > 0)
                    const SizedBox(height: DrivingCoachSpacing.cardGap),
                  _sectionCard(index),
                ],
              ];
        final List<Widget> children = <Widget>[
          if (progressController != null)
            CatalogMasteryNotice(progress: progressController!),
          if (availableTopicIds.length < 38) ...[
            const _CatalogAvailabilityNotice(),
            const SizedBox(height: DrivingCoachSpacing.cardGap),
          ],
          ...cards,
        ];

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: DrivingCoachSpacing.catalogContentMaxWidth,
            ),
            child: ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(
                gutter,
                DrivingCoachSpacing.pageVerticalPadding,
                gutter,
                DrivingCoachSpacing.pageVerticalPadding,
              ),
              children: children,
            ),
          ),
        );
      },
    );
  }
}

class _CardRow extends StatelessWidget {
  const _CardRow({required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(child: first),
          const SizedBox(width: DrivingCoachSpacing.cardGap),
          Expanded(child: second),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.section,
    required this.index,
    required this.topicFocusNodes,
    required this.onOpenTopic,
    this.progressController,
  });

  final SyllabusSection section;
  final int index;
  final Map<int, FocusNode> topicFocusNodes;
  final ValueChanged<SyllabusTopic> onOpenTopic;
  final ProgressController? progressController;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    const icons = [
      Icons.menu_book_outlined,
      Icons.traffic_outlined,
      Icons.directions_car_outlined,
      Icons.alt_route,
      Icons.health_and_safety_outlined,
    ];
    final dividerColor = scheme.outline.withValues(alpha: 0.26);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      sortKey: OrdinalSortKey(index.toDouble(), name: 'syllabus-section'),
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DrivingCoachSpacing.cardRadius),
          side: BorderSide(color: dividerColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(DrivingCoachSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.only(left: 58),
                child: Text(section.label, style: tokens.sectionLabelStyle),
              ),
              const SizedBox(height: DrivingCoachSpacing.labelToHeadingGap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      key: ValueKey('section-icon-$index'),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        icons[index],
                        color: scheme.onPrimary,
                        size: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      headingLevel: 2,
                      child: Text(
                        section.heading,
                        style: tokens.sectionHeadingStyle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: DrivingCoachSpacing.headingToTopicsGap),
              Divider(height: 1, thickness: 1, color: dividerColor),
              for (var i = 0; i < section.topics.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, thickness: 1, color: dividerColor),
                _TopicRow(
                  topic: section.topics[i],
                  focusNode: topicFocusNodes[section.topics[i].id],
                  onOpenTopic: onOpenTopic,
                  progressController: progressController,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({
    required this.topic,
    required this.focusNode,
    required this.onOpenTopic,
    this.progressController,
  });

  final SyllabusTopic topic;
  final FocusNode? focusNode;
  final ValueChanged<SyllabusTopic> onOpenTopic;
  final ProgressController? progressController;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final scheme = Theme.of(context).colorScheme;
    final bool actionable = focusNode != null;
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(
        vertical: DrivingCoachSpacing.topicRowVerticalPadding,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            key: ValueKey('lesson-number-${topic.id}'),
            constraints: BoxConstraints(
              minWidth: MediaQuery.textScalerOf(context).scale(34),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '${topic.id}',
              textAlign: TextAlign.center,
              style: tokens.lessonNumberStyle.copyWith(
                color: scheme.onSecondaryContainer,
              ),
            ),
          ),
          const SizedBox(width: DrivingCoachSpacing.lessonNumberGap),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(topic.title, style: tokens.bodyStyle),
                if (progressController != null)
                  CatalogTopicMastery(
                    key: ValueKey('catalog-mastery-${topic.id}'),
                    progress: progressController!,
                    topicId: topic.id,
                  ),
              ],
            ),
          ),
          if (actionable) ...<Widget>[
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: Icon(
                Icons.arrow_forward,
                color: scheme.onSurface,
                size: 20,
              ),
            ),
          ],
        ],
      ),
    );

    if (!actionable) {
      return MergeSemantics(child: row);
    }

    return MergeSemantics(
      child: Semantics(
        button: true,
        child: FocusRing(
          focusNode: focusNode!,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            key: ValueKey('lesson-action-${topic.id}'),
            focusNode: focusNode,
            onTap: () => onOpenTopic(topic),
            borderRadius: BorderRadius.circular(12),
            hoverColor: tokens.controlHover,
            highlightColor: tokens.controlPressed,
            splashColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: row,
          ),
        ),
      ),
    );
  }
}
