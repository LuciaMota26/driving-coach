import 'dart:async';

import 'package:driving_coach/app_theme.dart';
import 'package:driving_coach/focus_ring.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/syllabus_catalog_screen.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:driving_coach/topic_detail_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _ThemeCase = ({String name, ThemeMode mode, Brightness brightness});

final List<_ThemeCase> _themeCases = <_ThemeCase>[
  (name: 'light', mode: ThemeMode.light, brightness: Brightness.light),
  (name: 'dark', mode: ThemeMode.dark, brightness: Brightness.dark),
];

const String _catalogNotice =
    'Solo el tema 1 incluye una muestra de estudio. '
    'Los demás temas se muestran solo en el índice.';
const String _sampleNotice =
    'Esta es solo una muestra del tema 1: no cubre todo su contenido.';
const String _detailPendingStatus = 'Cargando muestra…';
const String _detailErrorMessage = 'No se pudo cargar la muestra.';
const ValueKey<String> _lessonOneActionKey = ValueKey<String>(
  'lesson-action-1',
);

void main() {
  late String catalogText;
  late String detailText;
  late TopicDetail sampleDetail;
  late SyllabusSection firstSection;

  setUpAll(() async {
    rootBundle.evict(syllabusCatalogAssetPath);
    rootBundle.evict(topicDetailAssetPath);
    catalogText = await readSyllabusCatalogAsset();
    detailText = await readTopicDetailAsset();
    rootBundle.evict(syllabusCatalogAssetPath);
    rootBundle.evict(topicDetailAssetPath);
    final sections = await loadSyllabusCatalog(() async => catalogText);
    firstSection = sections.first;
    sampleDetail = await loadTopicDetail(() async => detailText);
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Size viewport = const Size(1000, 700),
    ThemeMode initialThemeMode = ThemeMode.light,
    double textScaleFactor = 1,
    Future<String> Function()? readAsset,
    Future<String> Function()? readTopicAsset,
    Future<void> Function(ThemeMode mode)? writeThemeMode,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.platformDispatcher.textScaleFactorTestValue = textScaleFactor;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      DrivingCoachApp(
        key: UniqueKey(),
        initialThemeMode: initialThemeMode,
        writeThemeMode: writeThemeMode ?? (_) async {},
        readAsset: readAsset ?? () async => catalogText,
        readTopicAsset: readTopicAsset,
      ),
    );
  }

  Future<void> openCatalog(WidgetTester tester) async {
    final Finder temario = find.widgetWithText(FilledButton, 'Temario');
    await tester.ensureVisible(temario);
    await tester.pump();
    await tester.tap(temario);
    await tester.pumpAndSettle();
    expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
  }

  Future<void> pumpWhileAnimating(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> tapLessonOne(WidgetTester tester) async {
    final Finder action = find.byKey(_lessonOneActionKey);
    for (var i = 0; i < 20 && action.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
    }
    expect(action, findsOneWidget);
    await tester.ensureVisible(action);
    await tester.pump();
    await tester.tap(action);
  }

  Future<void> openLessonOne(WidgetTester tester) async {
    await tapLessonOne(tester);
    await tester.pumpAndSettle();
    expect(find.byType(TopicDetailScreen), findsOneWidget);
  }

  Future<void> chooseTheme(
    WidgetTester tester,
    String label, {
    bool settle = true,
  }) async {
    await tester.tap(find.byTooltip('Tema'));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await pumpWhileAnimating(tester);
    }
    await tester.tap(find.widgetWithText(MenuItemButton, label));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await pumpWhileAnimating(tester);
    }
  }

  Future<String?> focusByTab(
    WidgetTester tester,
    String debugLabel, {
    int maxTabs = 8,
  }) async {
    for (var i = 0; i < maxTabs; i++) {
      if (FocusManager.instance.primaryFocus?.debugLabel == debugLabel) {
        return debugLabel;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    return FocusManager.instance.primaryFocus?.debugLabel;
  }

  String expectedCitation(TopicDetail detail) {
    return 'Fuente: ${detail.source.citation}\n'
        'Edición del BOE: ${detail.source.editionDate} · '
        'Revisión de contenido: ${detail.source.reviewDate}';
  }

  String lessonLabel(SyllabusTopic topic) {
    return '${topic.id}\n${topic.title}';
  }

  Finder sourceFinder() => find.text(expectedCitation(sampleDetail));

  void expectDetailContent(WidgetTester tester) {
    expect(find.text('Tema 1'), findsOneWidget);
    expect(find.text(firstSection.topics[0].title), findsOneWidget);
    expect(find.text(_sampleNotice), findsOneWidget);
    expect(find.text(sampleDetail.sections[0].heading), findsOneWidget);
    expect(find.text(sampleDetail.sections[0].body), findsOneWidget);
    expect(find.text(sampleDetail.sections[1].heading), findsOneWidget);
    expect(find.text(sampleDetail.sections[1].body), findsOneWidget);
    expect(sourceFinder(), findsOneWidget);
    expect(
      find.textContaining('Real Decreto Legislativo 6/2015'),
      findsOneWidget,
    );
    expect(find.textContaining('Edición del BOE: 2026-06-26'), findsOneWidget);
    expect(
      find.textContaining('Revisión de contenido: 2026-12-26'),
      findsOneWidget,
    );
    expect(find.textContaining('boe.es'), findsNothing);
    expect(find.textContaining('https://'), findsNothing);
    expect(find.text(_detailPendingStatus), findsNothing);
    expect(find.text(_detailErrorMessage), findsNothing);
  }

  void expectDetailBodyHasNoActions(WidgetTester tester) {
    final Finder body = find.byType(SingleChildScrollView);
    expect(
      find.descendant(of: body, matching: find.byType(InkWell)),
      findsNothing,
    );
    expect(
      find.descendant(of: body, matching: find.byType(IconButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: body, matching: find.byType(FilledButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: body, matching: find.byType(ElevatedButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: body, matching: find.byType(OutlinedButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: body, matching: find.byType(TextButton)),
      findsNothing,
    );
    expect(
      find.descendant(of: body, matching: find.byType(ListTile)),
      findsNothing,
    );
    expect(find.text('Reintentar'), findsNothing);
  }

  void expectNoRetryControls(WidgetTester tester) {
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.byType(ListTile), findsNothing);
    expect(find.text('Reintentar'), findsNothing);
  }

  void expectNoDetailContent(WidgetTester tester) {
    expect(find.text(firstSection.topics[0].title), findsNothing);
    expect(find.text(_sampleNotice), findsNothing);
    expect(find.text(sampleDetail.sections[0].heading), findsNothing);
    expect(find.text(sampleDetail.sections[1].heading), findsNothing);
    expect(find.text(sampleDetail.sections[0].body), findsNothing);
    expect(find.text(sampleDetail.sections[1].body), findsNothing);
    expect(find.textContaining('Fuente:'), findsNothing);
    expect(find.textContaining('boe.es'), findsNothing);
    expect(find.textContaining('Edición del BOE'), findsNothing);
    expect(find.textContaining('Revisión de contenido'), findsNothing);
  }

  void expectNormalCatalog(WidgetTester tester) {
    expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
    expect(find.byType(TopicDetailScreen), findsNothing);
    expect(find.text(_catalogNotice), findsOneWidget);
    expect(find.byType(Card), findsNWidgets(5));
    expect(find.text(firstSection.topics[0].title), findsOneWidget);
    expect(find.text('38'), findsOneWidget);
    expect(find.byKey(_lessonOneActionKey), findsOneWidget);
    expect(find.text(_detailPendingStatus), findsNothing);
    expect(find.text(_detailErrorMessage), findsNothing);
  }

  void expectLessonOneFocus(WidgetTester tester) {
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Lesson 1 action');
    final FocusRingIndicator ring = tester.widget<FocusRingIndicator>(
      find.byType(FocusRingIndicator),
    );
    final tokens = DrivingCoachThemeTokens.of(
      tester.element(find.byType(SyllabusCatalogScreen)),
    );
    expect(ring.color, tokens.focusOutline);
    expect(ring.borderRadius, BorderRadius.circular(12));
  }

  void expectUntruncated(WidgetTester tester, Finder finder) {
    final Text widget = tester.widget<Text>(finder);
    expect(widget.maxLines, isNull);
    expect(widget.softWrap, isNot(false));
    expect(widget.overflow, isNot(TextOverflow.ellipsis));
    final RenderParagraph paragraph = tester.renderObject<RenderParagraph>(
      finder,
    );
    expect(paragraph.didExceedMaxLines, isFalse);
  }

  testWidgets(
    'catalog shows the notice and one named lesson 1 action while static rows '
    'do nothing',
    (tester) async {
      await pumpApp(tester, viewport: const Size(1000, 10000));
      await openCatalog(tester);

      expect(find.text(_catalogNotice), findsOneWidget);
      final lessonOne = firstSection.topics[0];
      final lessonTwo = firstSection.topics[1];
      final Finder action = find.byKey(_lessonOneActionKey);
      expect(action, findsOneWidget);
      expect(
        find.descendant(
          of: find.ancestor(of: action, matching: find.byType(MergeSemantics)),
          matching: find.byIcon(Icons.arrow_forward),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byIcon(Icons.arrow_forward),
        ),
        findsOneWidget,
      );

      final semantics = tester.ensureSemantics();
      try {
        final SemanticsData lessonOneData = tester
            .getSemantics(action)
            .getSemanticsData();
        expect(lessonOneData.label, lessonLabel(lessonOne));
        expect(lessonOneData.flagsCollection.isButton, isTrue);
        expect(lessonOneData.hasAction(SemanticsAction.tap), isTrue);

        final Finder staticRow = find.bySemanticsLabel(lessonLabel(lessonTwo));
        expect(staticRow, findsOneWidget);
        final SemanticsData lessonTwoData = tester
            .getSemantics(staticRow)
            .getSemanticsData();
        expect(lessonTwoData.flagsCollection.isButton, isFalse);
        expect(lessonTwoData.hasAction(SemanticsAction.tap), isFalse);
        expect(lessonTwoData.actions, 0);
      } finally {
        semantics.dispose();
      }

      await tester.tap(find.text(lessonTwo.title));
      await tester.pumpAndSettle();
      expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
      expect(find.byType(TopicDetailScreen), findsNothing);
    },
  );

  testWidgets(
    'mouse activation reads the bundled sample once and Back returns to the '
    'same catalog visit',
    (tester) async {
      var catalogReads = 0;
      var topicReads = 0;
      await pumpApp(
        tester,
        viewport: const Size(1000, 10000),
        readAsset: () {
          catalogReads++;
          return Future<String>.value(catalogText);
        },
        readTopicAsset: () {
          topicReads++;
          return readTopicDetailAsset();
        },
      );
      await openCatalog(tester);
      expect(catalogReads, 1);

      final catalogState = tester.state(find.byType(SyllabusCatalogScreen));
      final navigatorState = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      final catalogScroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );

      await openLessonOne(tester);
      expect(catalogReads, 1);
      expect(topicReads, 1);
      expect(find.byType(SyllabusCatalogScreen), findsNothing);
      expectDetailContent(tester);
      expectDetailBodyHasNoActions(tester);

      final tokens = DrivingCoachThemeTokens.of(
        tester.element(find.byType(TopicDetailScreen)),
      );
      final pageTitle = tester.widget<Text>(
        find.text(firstSection.topics[0].title),
      );
      expect(pageTitle.style, same(tokens.pageTitleStyle));
      final notice = tester.widget<Text>(find.text(_sampleNotice));
      expect(notice.style, same(tokens.bodyStyle));
      final headingOne = tester.widget<Text>(
        find.text(sampleDetail.sections[0].heading),
      );
      expect(headingOne.style, same(tokens.sectionHeadingStyle));
      final bodyOne = tester.widget<Text>(
        find.text(sampleDetail.sections[0].body),
      );
      expect(bodyOne.style, same(tokens.bodyStyle));
      final citation = tester.widget<Text>(sourceFinder());
      expect(citation.style, same(tokens.sectionLabelStyle));

      final double headingOneTop = tester
          .getTopLeft(find.text(sampleDetail.sections[0].heading))
          .dy;
      final double bodyOneTop = tester
          .getTopLeft(find.text(sampleDetail.sections[0].body))
          .dy;
      final double headingTwoTop = tester
          .getTopLeft(find.text(sampleDetail.sections[1].heading))
          .dy;
      final double bodyTwoTop = tester
          .getTopLeft(find.text(sampleDetail.sections[1].body))
          .dy;
      final double sourceTop = tester.getTopLeft(sourceFinder()).dy;
      expect(headingOneTop, lessThan(bodyOneTop));
      expect(bodyOneTop, lessThan(headingTwoTop));
      expect(headingTwoTop, lessThan(bodyTwoTop));
      expect(bodyTwoTop, lessThan(sourceTop));

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expectNormalCatalog(tester);
      expect(catalogReads, 1);
      expect(topicReads, 1);
      expect(
        tester.state(find.byType(SyllabusCatalogScreen)),
        same(catalogState),
      );
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)),
        same(navigatorState),
      );
      expect(
        tester.state<ScrollableState>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          ),
        ),
        same(catalogScroll),
      );
      expectLessonOneFocus(tester);
    },
  );

  testWidgets(
    'keyboard opens lesson 1 and Back restores focus to the lesson 1 action',
    (tester) async {
      var catalogReads = 0;
      var topicReads = 0;
      await pumpApp(
        tester,
        viewport: const Size(1000, 10000),
        readAsset: () {
          catalogReads++;
          return Future<String>.value(catalogText);
        },
        readTopicAsset: () {
          topicReads++;
          return Future<String>.value(detailText);
        },
      );
      await openCatalog(tester);
      final catalogState = tester.state(find.byType(SyllabusCatalogScreen));

      expect(await focusByTab(tester, 'Lesson 1 action'), 'Lesson 1 action');
      expectLessonOneFocus(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TopicDetailScreen), findsOneWidget);
      expect(topicReads, 1);
      expect(catalogReads, 1);
      expectDetailContent(tester);

      expect(
        await focusByTab(tester, 'Topic detail back'),
        'Topic detail back',
      );
      final FocusRingIndicator detailBackRing = tester
          .widget<FocusRingIndicator>(find.byType(FocusRingIndicator));
      final detailTokens = DrivingCoachThemeTokens.of(
        tester.element(find.byType(TopicDetailScreen)),
      );
      expect(detailBackRing.color, detailTokens.focusOutline);

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expectNormalCatalog(tester);
      expect(catalogReads, 1);
      expect(topicReads, 1);
      expect(
        tester.state(find.byType(SyllabusCatalogScreen)),
        same(catalogState),
      );
      expectLessonOneFocus(tester);
    },
  );

  testWidgets(
    'theme changes on detail apply in place without replacing the route or '
    'restarting the sample read',
    (tester) async {
      final writes = <ThemeMode>[];
      var catalogReads = 0;
      var topicReads = 0;
      await pumpApp(
        tester,
        viewport: const Size(1000, 10000),
        initialThemeMode: ThemeMode.light,
        writeThemeMode: (mode) async => writes.add(mode),
        readAsset: () {
          catalogReads++;
          return Future<String>.value(catalogText);
        },
        readTopicAsset: () {
          topicReads++;
          return Future<String>.value(detailText);
        },
      );
      await openCatalog(tester);
      final catalogState = tester.state(find.byType(SyllabusCatalogScreen));
      await openLessonOne(tester);
      expect(topicReads, 1);
      final detailState = tester.state(find.byType(TopicDetailScreen));
      final navigatorState = tester.state<NavigatorState>(
        find.byType(Navigator),
      );
      final ScrollController detailScroll = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .controller!;
      expect(
        Theme.of(tester.element(find.byType(TopicDetailScreen))).brightness,
        Brightness.light,
      );

      await chooseTheme(tester, 'Dark');

      expect(writes, <ThemeMode>[ThemeMode.dark]);
      expect(
        Theme.of(tester.element(find.byType(TopicDetailScreen))).brightness,
        Brightness.dark,
      );
      expect(tester.state(find.byType(TopicDetailScreen)), same(detailState));
      expect(
        tester.state<NavigatorState>(find.byType(Navigator)),
        same(navigatorState),
      );
      expect(
        tester.state(find.byType(SyllabusCatalogScreen, skipOffstage: false)),
        same(catalogState),
      );
      expect(
        tester
            .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
            .controller,
        same(detailScroll),
      );
      expect(catalogReads, 1);
      expect(topicReads, 1);
      expectDetailContent(tester);

      final darkTokens = DrivingCoachThemeTokens.of(
        tester.element(find.byType(TopicDetailScreen)),
      );
      expect(
        darkTokens.pageTitleStyle.color,
        DrivingCoachThemes.dark.colorScheme.onSurface,
      );
      expect(
        tester.widget<Text>(find.text(firstSection.topics[0].title)).style,
        same(darkTokens.pageTitleStyle),
      );
      expect(
        tester.widget<Text>(find.text(sampleDetail.sections[0].heading)).style,
        same(darkTokens.sectionHeadingStyle),
      );
      expect(
        tester.widget<Text>(find.text(sampleDetail.sections[0].body)).style,
        same(darkTokens.bodyStyle),
      );
      expect(
        tester.widget<Text>(sourceFinder()).style,
        same(darkTokens.sectionLabelStyle),
      );
      expect(
        Theme.of(tester.element(find.byType(TopicDetailScreen))).colorScheme,
        DrivingCoachThemes.dark.colorScheme,
      );

      await chooseTheme(tester, 'Light');

      expect(writes, <ThemeMode>[ThemeMode.dark, ThemeMode.light]);
      expect(
        Theme.of(tester.element(find.byType(TopicDetailScreen))).brightness,
        Brightness.light,
      );
      expect(tester.state(find.byType(TopicDetailScreen)), same(detailState));
      expect(catalogReads, 1);
      expect(topicReads, 1);
      expectDetailContent(tester);
    },
  );

  for (final _ThemeCase themeCase in _themeCases) {
    testWidgets(
      '${themeCase.name} pending detail keeps Back and Theme, changes theme '
      'in place and has no partial sample',
      (tester) async {
        final completer = Completer<String>();
        final writes = <ThemeMode>[];
        var catalogReads = 0;
        var topicReads = 0;
        await pumpApp(
          tester,
          viewport: const Size(1000, 10000),
          initialThemeMode: themeCase.mode,
          writeThemeMode: (mode) async => writes.add(mode),
          readAsset: () {
            catalogReads++;
            return Future<String>.value(catalogText);
          },
          readTopicAsset: () {
            topicReads++;
            return completer.future;
          },
        );
        await openCatalog(tester);
        final catalogState = tester.state(find.byType(SyllabusCatalogScreen));
        final navigatorState = tester.state<NavigatorState>(
          find.byType(Navigator),
        );

        await tapLessonOne(tester);
        await tester.pump();
        await pumpWhileAnimating(tester);

        expect(find.byType(TopicDetailScreen), findsOneWidget);
        expect(find.text('Tema 1'), findsOneWidget);
        expect(find.text(_detailPendingStatus), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text(_detailErrorMessage), findsNothing);
        expectNoDetailContent(tester);
        expect(find.byTooltip('Back'), findsOneWidget);
        expect(find.byTooltip('Tema'), findsOneWidget);
        expect(catalogReads, 1);
        expect(topicReads, 1);

        final semantics = tester.ensureSemantics();
        try {
          final Finder statusFinder = find.bySemanticsLabel(
            _detailPendingStatus,
          );
          expect(statusFinder, findsOneWidget);
          final SemanticsData statusData = tester
              .getSemantics(statusFinder)
              .getSemanticsData();
          expect(statusData.label, _detailPendingStatus);
          expect(statusData.flagsCollection.isLiveRegion, isTrue);
        } finally {
          semantics.dispose();
        }

        final detailState = tester.state(find.byType(TopicDetailScreen));
        final target = themeCase.mode == ThemeMode.light
            ? _themeCases.firstWhere((item) => item.mode == ThemeMode.dark)
            : _themeCases.firstWhere((item) => item.mode == ThemeMode.light);
        await chooseTheme(
          tester,
          target.mode == ThemeMode.dark ? 'Dark' : 'Light',
          settle: false,
        );

        expect(writes, <ThemeMode>[target.mode]);
        expect(
          Theme.of(tester.element(find.byType(TopicDetailScreen))).brightness,
          target.brightness,
        );
        expect(tester.state(find.byType(TopicDetailScreen)), same(detailState));
        expect(
          tester.state<NavigatorState>(find.byType(Navigator)),
          same(navigatorState),
        );
        expect(
          tester.state(find.byType(SyllabusCatalogScreen, skipOffstage: false)),
          same(catalogState),
        );
        expect(catalogReads, 1);
        expect(topicReads, 1);
        expect(find.text(_detailPendingStatus), findsOneWidget);
        expectNoDetailContent(tester);

        await tester.tap(find.byTooltip('Back'));
        await tester.pump();
        await pumpWhileAnimating(tester);

        expectNormalCatalog(tester);
        expect(catalogReads, 1);
        expect(topicReads, 1);
        expectLessonOneFocus(tester);

        completer.complete(detailText);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expectNormalCatalog(tester);
        expect(catalogReads, 1);
        expect(topicReads, 1);
      },
    );

    testWidgets(
      '${themeCase.name} detail read failure shows only the short error, keeps '
      'Back and Theme and returns to the same catalog visit',
      (tester) async {
        final writes = <ThemeMode>[];
        var catalogReads = 0;
        var topicReads = 0;
        await pumpApp(
          tester,
          viewport: const Size(1000, 10000),
          initialThemeMode: themeCase.mode,
          writeThemeMode: (mode) async => writes.add(mode),
          readAsset: () {
            catalogReads++;
            return Future<String>.value(catalogText);
          },
          readTopicAsset: () {
            topicReads++;
            return Future<String>.value('{"topicId": 1}');
          },
        );
        await openCatalog(tester);
        final catalogState = tester.state(find.byType(SyllabusCatalogScreen));
        final navigatorState = tester.state<NavigatorState>(
          find.byType(Navigator),
        );

        await openLessonOne(tester);
        expect(find.text('Tema 1'), findsOneWidget);
        expect(find.text(_detailErrorMessage), findsOneWidget);
        expect(find.text(_detailPendingStatus), findsNothing);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(SingleChildScrollView), findsNothing);
        expectNoDetailContent(tester);
        expectNoRetryControls(tester);
        expect(find.byTooltip('Back'), findsOneWidget);
        expect(find.byTooltip('Tema'), findsOneWidget);

        final tokens = DrivingCoachThemeTokens.of(
          tester.element(find.byType(TopicDetailScreen)),
        );
        expect(
          tester.widget<Text>(find.text(_detailErrorMessage)).style,
          same(tokens.errorStyle),
        );
        expect(catalogReads, 1);
        expect(topicReads, 1);

        final semantics = tester.ensureSemantics();
        try {
          final Finder errorFinder = find.bySemanticsLabel(_detailErrorMessage);
          expect(errorFinder, findsOneWidget);
          final SemanticsData errorData = tester
              .getSemantics(errorFinder)
              .getSemanticsData();
          expect(errorData.label, _detailErrorMessage);
          expect(errorData.flagsCollection.isLiveRegion, isTrue);
        } finally {
          semantics.dispose();
        }

        final detailState = tester.state(find.byType(TopicDetailScreen));
        final target = themeCase.mode == ThemeMode.light
            ? _themeCases.firstWhere((item) => item.mode == ThemeMode.dark)
            : _themeCases.firstWhere((item) => item.mode == ThemeMode.light);
        await chooseTheme(
          tester,
          target.mode == ThemeMode.dark ? 'Dark' : 'Light',
        );

        expect(writes, <ThemeMode>[target.mode]);
        expect(
          Theme.of(tester.element(find.byType(TopicDetailScreen))).brightness,
          target.brightness,
        );
        expect(tester.state(find.byType(TopicDetailScreen)), same(detailState));
        expect(
          tester.state<NavigatorState>(find.byType(Navigator)),
          same(navigatorState),
        );
        expect(
          tester.state(find.byType(SyllabusCatalogScreen, skipOffstage: false)),
          same(catalogState),
        );
        expect(catalogReads, 1);
        expect(topicReads, 1);
        expect(find.text(_detailErrorMessage), findsOneWidget);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expectNormalCatalog(tester);
        expect(catalogReads, 1);
        expect(topicReads, 1);
        expectLessonOneFocus(tester);

        await openLessonOne(tester);
        expect(topicReads, 2);
        expect(find.text(_detailErrorMessage), findsOneWidget);
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        expectNormalCatalog(tester);
        expect(catalogReads, 1);
        expect(topicReads, 2);
      },
    );

    testWidgets(
      '${themeCase.name} detail wraps, scrolls vertically and fits the narrow '
      'supported width including 200% text scale',
      (tester) async {
        for (final double scale in const <double>[1, 2]) {
          final String prefix = '${themeCase.name} scale $scale';
          await pumpApp(
            tester,
            viewport: const Size(320, 480),
            initialThemeMode: themeCase.mode,
            textScaleFactor: scale,
            readAsset: () async => catalogText,
            readTopicAsset: () async => detailText,
          );
          await openCatalog(tester);
          await openLessonOne(tester);
          expect(tester.takeException(), isNull, reason: prefix);

          expect(find.byType(SingleChildScrollView), findsOneWidget);
          final Finder scrollableFinder = find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(Scrollable),
          );
          expect(scrollableFinder, findsOneWidget);
          final ScrollableState scrollable = tester.state<ScrollableState>(
            scrollableFinder,
          );
          expect(
            scrollable.position.axisDirection,
            AxisDirection.down,
            reason: '$prefix vertical only',
          );
          expect(
            scrollable.position.maxScrollExtent,
            greaterThan(0),
            reason: '$prefix scrollable content',
          );

          final List<Finder> keyTexts = <Finder>[
            find.text(firstSection.topics[0].title),
            find.text(_sampleNotice),
            find.text(sampleDetail.sections[0].heading),
            find.text(sampleDetail.sections[0].body),
            find.text(sampleDetail.sections[1].heading),
            find.text(sampleDetail.sections[1].body),
            sourceFinder(),
          ];
          for (final Finder text in keyTexts) {
            expect(text, findsOneWidget, reason: '$prefix $text');
            expectUntruncated(tester, text);
            final Rect rect = tester.getRect(text);
            expect(
              rect.left,
              greaterThanOrEqualTo(0),
              reason: '$prefix $text left',
            );
            expect(
              rect.right,
              lessThanOrEqualTo(320 + 0.01),
              reason: '$prefix $text right',
            );
          }

          final Rect viewportRect = tester.getRect(
            find.byType(SingleChildScrollView),
          );
          for (final Finder text in keyTexts) {
            await tester.ensureVisible(text);
            await tester.pumpAndSettle();
            Rect rect = tester.getRect(text);
            expect(
              rect.top,
              greaterThanOrEqualTo(viewportRect.top - 0.01),
              reason: '$prefix reachable $text start',
            );
            expect(
              rect.top,
              lessThan(viewportRect.bottom),
              reason: '$prefix visible $text start',
            );
            if (rect.bottom > viewportRect.bottom) {
              final double overflow = rect.bottom - viewportRect.bottom + 1;
              final double targetOffset = scrollable.position.pixels + overflow;
              scrollable.position.jumpTo(
                targetOffset > scrollable.position.maxScrollExtent
                    ? scrollable.position.maxScrollExtent
                    : targetOffset,
              );
              await tester.pumpAndSettle();
              rect = tester.getRect(text);
            }
            expect(
              rect.bottom,
              lessThanOrEqualTo(viewportRect.bottom + 0.01),
              reason: '$prefix reachable $text end',
            );
          }

          final tokens = DrivingCoachThemeTokens.of(
            tester.element(find.byType(TopicDetailScreen)),
          );
          expect(
            tester.widget<Text>(find.text(firstSection.topics[0].title)).style,
            same(tokens.pageTitleStyle),
            reason: '$prefix heading role',
          );
          expect(
            tester
                .widget<Text>(find.text(sampleDetail.sections[0].heading))
                .style,
            same(tokens.sectionHeadingStyle),
            reason: '$prefix section role',
          );
          expect(
            tester.widget<Text>(find.text(sampleDetail.sections[0].body)).style,
            same(tokens.bodyStyle),
            reason: '$prefix body role',
          );
          expect(
            tester.widget<Text>(sourceFinder()).style,
            same(tokens.sectionLabelStyle),
            reason: '$prefix source role',
          );
          expect(
            Theme.of(tester.element(find.byType(TopicDetailScreen)))
                .colorScheme,
            themeCase.mode == ThemeMode.light
                ? DrivingCoachThemes.light.colorScheme
                : DrivingCoachThemes.dark.colorScheme,
            reason: '$prefix theme pair',
          );
          expect(tester.takeException(), isNull, reason: prefix);
        }
      },
    );
  }

  testWidgets('detail reading column is centered and width-capped on wide '
      'screens', (tester) async {
    await pumpApp(
      tester,
      viewport: const Size(1400, 800),
      initialThemeMode: ThemeMode.light,
      readAsset: () async => catalogText,
      readTopicAsset: () async => detailText,
    );
    await openCatalog(tester);
    await openLessonOne(tester);

    final Rect headingRect = tester.getRect(
      find.text(firstSection.topics[0].title),
    );
    const double viewportWidth = 1400;
    const double gutter = DrivingCoachSpacing.narrowGutter;
    const double columnWidth = DrivingCoachSpacing.homeContentMaxWidth;
    final double expectedLeft =
        gutter + (viewportWidth - gutter * 2 - columnWidth) / 2;
    expect(headingRect.width, closeTo(columnWidth, 0.01));
    expect(headingRect.left, closeTo(expectedLeft, 0.01));
    expect(headingRect.right, closeTo(viewportWidth - expectedLeft, 0.01));
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
