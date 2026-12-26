import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'focus_ring.dart';
import 'syllabus_catalog.dart';
import 'theme_menu.dart';
import 'topic_detail.dart';

class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({
    super.key,
    required this.topic,
    this.readAsset,
    required this.themeMode,
    required this.onThemeModeSelected,
  });

  final SyllabusTopic topic;
  final Future<String> Function()? readAsset;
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
      widget.readAsset ?? readTopicDetailAsset,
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

  static const String status = 'Cargando muestra…';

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

  static const String message = 'No se pudo cargar la muestra.';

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

class _TopicDetailContent extends StatelessWidget {
  const _TopicDetailContent({
    required this.topic,
    required this.detail,
    required this.controller,
  });

  final SyllabusTopic topic;
  final TopicDetail detail;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    final tokens = DrivingCoachThemeTokens.of(context);
    final source = detail.source;
    return SingleChildScrollView(
      controller: controller,
      padding: const EdgeInsets.symmetric(
        horizontal: DrivingCoachSpacing.narrowGutter,
        vertical: DrivingCoachSpacing.pageVerticalPadding,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DrivingCoachSpacing.homeContentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Semantics(
                header: true,
                child: Text(topic.title, style: tokens.pageTitleStyle),
              ),
              const SizedBox(height: 12),
              Text(
                'Esta es solo una muestra del tema ${topic.id}: '
                'no cubre todo su contenido.',
                style: tokens.bodyStyle,
              ),
              const SizedBox(height: 24),
              for (
                var index = 0;
                index < detail.sections.length;
                index++
              ) ...<Widget>[
                if (index > 0) const SizedBox(height: 24),
                Semantics(
                  container: true,
                  header: true,
                  headingLevel: 2,
                  child: Text(
                    detail.sections[index].heading,
                    style: tokens.sectionHeadingStyle,
                  ),
                ),
                const SizedBox(height: 8),
                Text(detail.sections[index].body, style: tokens.bodyStyle),
              ],
              const SizedBox(height: 24),
              Text(
                'Fuente: ${source.citation}\n'
                'Edición del BOE: ${source.editionDate} · '
                'Revisión de contenido: ${source.reviewDate}',
                style: tokens.sectionLabelStyle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
