import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'app_theme.dart';
import 'focus_ring.dart';
import 'syllabus_catalog.dart';
import 'theme_menu.dart';

class SyllabusCatalogScreen extends StatefulWidget {
  const SyllabusCatalogScreen({
    super.key,
    this.readAsset,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final Future<String> Function()? readAsset;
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

class _CatalogContent extends StatelessWidget {
  const _CatalogContent({required this.sections, required this.controller});

  final List<SyllabusSection> sections;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool wide =
            constraints.maxWidth >= DrivingCoachSpacing.wideLayoutBreakpoint;
        final double gutter = wide
            ? DrivingCoachSpacing.wideGutter
            : DrivingCoachSpacing.narrowGutter;
        final List<Widget> children = wide
            ? <Widget>[
                _CardRow(
                  first: _SectionCard(section: sections[0], index: 0),
                  second: _SectionCard(section: sections[1], index: 1),
                ),
                const SizedBox(height: DrivingCoachSpacing.cardGap),
                _CardRow(
                  first: _SectionCard(section: sections[2], index: 2),
                  second: _SectionCard(section: sections[3], index: 3),
                ),
                const SizedBox(height: DrivingCoachSpacing.cardGap),
                _SectionCard(section: sections[4], index: 4),
              ]
            : <Widget>[
                for (
                  var index = 0;
                  index < sections.length;
                  index++
                ) ...<Widget>[
                  if (index > 0)
                    const SizedBox(height: DrivingCoachSpacing.cardGap),
                  _SectionCard(section: sections[index], index: index),
                ],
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(child: first),
        const SizedBox(width: DrivingCoachSpacing.cardGap),
        Expanded(child: second),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.index});

  final SyllabusSection section;
  final int index;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      sortKey: OrdinalSortKey(index.toDouble(), name: 'syllabus-section'),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(DrivingCoachSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(section.label, style: tokens.sectionLabelStyle),
              const SizedBox(height: DrivingCoachSpacing.labelToHeadingGap),
              Semantics(
                container: true,
                header: true,
                headingLevel: 2,
                child: Text(section.heading, style: tokens.sectionHeadingStyle),
              ),
              const SizedBox(height: DrivingCoachSpacing.headingToTopicsGap),
              for (final topic in section.topics)
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: DrivingCoachSpacing.topicRowVerticalPadding,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('${topic.id}.', style: tokens.lessonNumberStyle),
                        const SizedBox(
                          width: DrivingCoachSpacing.lessonNumberGap,
                        ),
                        Expanded(
                          child: Text(topic.title, style: tokens.bodyStyle),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
