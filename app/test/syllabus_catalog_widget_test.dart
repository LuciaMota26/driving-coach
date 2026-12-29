import 'dart:async';
import 'dart:convert';

import 'package:driving_coach/app_theme.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/syllabus_catalog_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAssetBundle extends CachingAssetBundle {
  _TestAssetBundle({this.entries = const <String, String>{}, this.loadError});

  final Map<String, String> entries;
  final Object? loadError;

  @override
  Future<ByteData> load(String key) async {
    final error = loadError;
    if (error != null) {
      throw error;
    }

    final content = entries[key];
    if (content == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }

    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }
}

typedef _ThemeCase = ({String name, ThemeMode mode, Brightness brightness});

final List<_ThemeCase> _themeCases = <_ThemeCase>[
  (name: 'light', mode: ThemeMode.light, brightness: Brightness.light),
  (name: 'dark', mode: ThemeMode.dark, brightness: Brightness.dark),
];

const String _pendingStatus = 'Cargando temario…';
const String _errorMessage = 'No se pudo cargar el temario.';
const String _catalogNotice = 'Algunos temas aún están en preparación.';

void main() {
  late String validAssetText;

  setUpAll(() async {
    validAssetText = await readSyllabusCatalogAsset();
    rootBundle.evict(syllabusCatalogAssetPath);
  });

  Future<String> loadAssetText() {
    rootBundle.evict(syllabusCatalogAssetPath);
    return readSyllabusCatalogAsset();
  }

  Map<String, dynamic> catalogCopy() {
    return jsonDecode(validAssetText) as Map<String, dynamic>;
  }

  List<dynamic> sectionsOf(Map<String, dynamic> catalog) {
    return catalog['sections'] as List<dynamic>;
  }

  Map<String, dynamic> sectionAt(Map<String, dynamic> catalog, int index) {
    return sectionsOf(catalog)[index] as Map<String, dynamic>;
  }

  List<dynamic> topicsOf(Map<String, dynamic> catalog, int sectionIndex) {
    return sectionAt(catalog, sectionIndex)['topics'] as List<dynamic>;
  }

  Map<String, dynamic> topicAt(
    Map<String, dynamic> catalog,
    int sectionIndex,
    int topicIndex,
  ) {
    return topicsOf(catalog, sectionIndex)[topicIndex] as Map<String, dynamic>;
  }

  Future<void> useViewport(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<String> openCatalog(WidgetTester tester) async {
    final assetText = await loadAssetText();
    await tester.pumpWidget(const DrivingCoachApp());
    await tester.ensureVisible(find.text('Temario'));
    await tester.tap(find.text('Temario'));
    await tester.pumpAndSettle();
    return assetText;
  }

  Future<void> pumpWhileAnimating(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  List<String> expectedCatalogTexts(List<SyllabusSection> sections) {
    return <String>[
      for (final section in sections) ...<String>[
        section.label,
        section.heading,
        for (final topic in section.topics) ...<String>[
          '${topic.id}',
          topic.title,
        ],
      ],
    ];
  }

  void expectNoCatalogRows(
    WidgetTester tester, {
    required String reasonPrefix,
  }) {
    expect(
      find.byType(ListView),
      findsNothing,
      reason: '$reasonPrefix no list',
    );
    expect(find.byType(Card), findsNothing, reason: '$reasonPrefix no cards');
    for (final label in const [
      'SECCIÓN 1',
      'SECCIÓN 2',
      'SECCIÓN 3',
      'SECCIÓN 4',
      'SECCIÓN 5',
    ]) {
      expect(find.text(label), findsNothing, reason: '$reasonPrefix no $label');
    }
    expect(
      find.text('CONCEPTOS BÁSICOS Y NORMAS DE CIRCULACIÓN'),
      findsNothing,
      reason: '$reasonPrefix no first heading',
    );
    expect(
      find.text('Conceptos básicos'),
      findsNothing,
      reason: '$reasonPrefix no first topic',
    );
    expect(find.text('1'), findsNothing, reason: '$reasonPrefix no lesson 1');
    expect(
      find.text(_catalogNotice),
      findsNothing,
      reason: '$reasonPrefix no sample notice',
    );
    expect(
      find.text('Comportamiento en caso de accidente'),
      findsNothing,
      reason: '$reasonPrefix no last topic',
    );
    expect(find.text('38'), findsNothing, reason: '$reasonPrefix no lesson 38');
  }

  void expectNoRecoveryActions(
    WidgetTester tester, {
    required String reasonPrefix,
  }) {
    expect(find.byType(FilledButton), findsNothing, reason: reasonPrefix);
    expect(find.byType(ElevatedButton), findsNothing, reason: reasonPrefix);
    expect(find.byType(OutlinedButton), findsNothing, reason: reasonPrefix);
    expect(find.byType(TextButton), findsNothing, reason: reasonPrefix);
    expect(
      find.byType(FloatingActionButton),
      findsNothing,
      reason: reasonPrefix,
    );
    expect(find.byType(ListTile), findsNothing, reason: reasonPrefix);
    expect(find.text('Reintentar'), findsNothing, reason: reasonPrefix);
  }

  void expectCatalogAppBar(
    WidgetTester tester, {
    required String reasonPrefix,
  }) {
    final Finder appBar = find.byType(AppBar);
    expect(appBar, findsOneWidget, reason: '$reasonPrefix app bar');
    expect(
      tester.getSize(appBar).height,
      DrivingCoachSpacing.appBarHeight,
      reason: '$reasonPrefix app bar height',
    );
    final Finder title = find.descendant(
      of: appBar,
      matching: find.text('Temario'),
    );
    expect(title, findsOneWidget, reason: '$reasonPrefix app bar title');
    final BuildContext titleContext = tester.element(title);
    final TextStyle style = DefaultTextStyle.of(titleContext).style;
    final DrivingCoachThemeTokens tokens = DrivingCoachThemeTokens.of(
      titleContext,
    );
    expect(
      style.fontFamily,
      'Bodoni Moda',
      reason: '$reasonPrefix catalog title font',
    );
    expect(
      style.fontSize,
      tokens.sectionHeadingStyle.fontSize,
      reason: '$reasonPrefix catalog title size',
    );
    expect(
      style.fontWeight,
      tokens.sectionHeadingStyle.fontWeight,
      reason: '$reasonPrefix catalog title weight',
    );
    expect(
      style.color,
      Theme.of(titleContext).colorScheme.onSurface,
      reason: '$reasonPrefix catalog title colour',
    );
    expect(find.byTooltip('Back'), findsOneWidget, reason: reasonPrefix);
    expect(find.byTooltip('Tema'), findsOneWidget, reason: reasonPrefix);
  }

  void expectPendingState(
    WidgetTester tester, {
    required _ThemeCase themeCase,
    required String reasonPrefix,
  }) {
    expect(
      find.byType(SyllabusCatalogScreen),
      findsOneWidget,
      reason: '$reasonPrefix catalog route',
    );
    final BuildContext context = tester.element(
      find.byType(SyllabusCatalogScreen),
    );
    final ThemeData theme = Theme.of(context);
    final tokens = DrivingCoachThemeTokens.of(context);
    expect(
      theme.brightness,
      themeCase.brightness,
      reason: '$reasonPrefix brightness',
    );
    expect(theme.scaffoldBackgroundColor, theme.colorScheme.surface);
    expect(theme.progressIndicatorTheme.color, theme.colorScheme.primary);

    final statusFinder = find.text(_pendingStatus);
    expect(statusFinder, findsOneWidget, reason: '$reasonPrefix status');
    final Text status = tester.widget<Text>(statusFinder);
    expect(status.style, same(tokens.bodyStyle), reason: '$reasonPrefix style');
    expect(
      status.style!.color,
      theme.colorScheme.onSurface,
      reason: '$reasonPrefix colour',
    );
    expect(status.textAlign, TextAlign.center);
    expect(status.maxLines, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(_errorMessage), findsNothing);

    expectNoCatalogRows(tester, reasonPrefix: reasonPrefix);
    expectNoRecoveryActions(tester, reasonPrefix: reasonPrefix);
    expectCatalogAppBar(tester, reasonPrefix: reasonPrefix);
  }

  void expectCatalogFailureState(
    WidgetTester tester, {
    required _ThemeCase themeCase,
    required String reasonPrefix,
  }) {
    expect(
      find.byType(SyllabusCatalogScreen),
      findsOneWidget,
      reason: '$reasonPrefix catalog route',
    );
    final BuildContext context = tester.element(
      find.byType(SyllabusCatalogScreen),
    );
    final ThemeData theme = Theme.of(context);
    final tokens = DrivingCoachThemeTokens.of(context);
    expect(
      theme.brightness,
      themeCase.brightness,
      reason: '$reasonPrefix brightness',
    );
    expect(theme.scaffoldBackgroundColor, theme.colorScheme.surface);

    final errorFinder = find.text(_errorMessage);
    expect(errorFinder, findsOneWidget, reason: '$reasonPrefix error text');
    final Text error = tester.widget<Text>(errorFinder);
    expect(error.style, same(tokens.errorStyle), reason: '$reasonPrefix style');
    expect(
      error.style!.color,
      theme.colorScheme.error,
      reason: '$reasonPrefix colour',
    );
    expect(error.textAlign, TextAlign.center);
    expect(error.maxLines, isNull);
    expect(find.text(_pendingStatus), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    expectNoCatalogRows(tester, reasonPrefix: reasonPrefix);
    expectNoRecoveryActions(tester, reasonPrefix: reasonPrefix);
    expectCatalogAppBar(tester, reasonPrefix: reasonPrefix);
  }

  void expectFailureAccessibleStatus(
    WidgetTester tester, {
    required String reasonPrefix,
  }) {
    final SemanticsHandle handle = tester.ensureSemantics();
    try {
      final errorFinder = find.bySemanticsLabel(_errorMessage);
      expect(
        errorFinder,
        findsOneWidget,
        reason: '$reasonPrefix error semantics',
      );
      final SemanticsData data = tester
          .getSemantics(errorFinder)
          .getSemanticsData();
      expect(data.label, _errorMessage, reason: '$reasonPrefix label');
      expect(
        data.flagsCollection.isLiveRegion,
        isTrue,
        reason: '$reasonPrefix live region',
      );
      expect(
        find.bySemanticsLabel('Tema'),
        findsOneWidget,
        reason: '$reasonPrefix theme control semantics',
      );
    } finally {
      handle.dispose();
    }
  }

  Future<void> expectCatalogErrorAndBack(
    WidgetTester tester,
    _ThemeCase themeCase,
    Future<String> Function() reader,
  ) async {
    await useViewport(tester, const Size(1000, 700));
    var readCount = 0;
    final writes = <ThemeMode>[];
    await tester.pumpWidget(
      DrivingCoachApp(
        initialThemeMode: themeCase.mode,
        writeThemeMode: (mode) async => writes.add(mode),
        readAsset: () {
          readCount++;
          return reader();
        },
      ),
    );
    await tester.tap(find.text('Temario'));
    await tester.pumpAndSettle();

    expect(readCount, 1);
    expectCatalogFailureState(
      tester,
      themeCase: themeCase,
      reasonPrefix: '${themeCase.name} initial failure',
    );
    expectFailureAccessibleStatus(
      tester,
      reasonPrefix: '${themeCase.name} initial failure',
    );
    final catalogState = tester.state(find.byType(SyllabusCatalogScreen));
    final navigatorState = tester.state<NavigatorState>(find.byType(Navigator));

    tester.view.physicalSize = const Size(320, 700);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(readCount, 1);
    expect(
      tester.state(find.byType(SyllabusCatalogScreen)),
      same(catalogState),
    );
    expectCatalogFailureState(
      tester,
      themeCase: themeCase,
      reasonPrefix: '${themeCase.name} narrow failure',
    );

    tester.view.physicalSize = const Size(1000, 700);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(readCount, 1);
    expectCatalogFailureState(
      tester,
      themeCase: themeCase,
      reasonPrefix: '${themeCase.name} resized wide failure',
    );

    await tester.tap(find.byTooltip('Tema'));
    await tester.pumpAndSettle();
    for (final label in const ['System', 'Light', 'Dark']) {
      expect(
        find.widgetWithText(MenuItemButton, label),
        findsOneWidget,
        reason: '${themeCase.name} menu option $label after failure',
      );
    }
    final targetCase = themeCase.mode == ThemeMode.light
        ? _themeCases.firstWhere((c) => c.mode == ThemeMode.dark)
        : _themeCases.firstWhere((c) => c.mode == ThemeMode.light);
    final targetLabel = targetCase.mode == ThemeMode.dark ? 'Dark' : 'Light';
    await tester.tap(find.widgetWithText(MenuItemButton, targetLabel));
    await tester.pumpAndSettle();

    expect(writes, <ThemeMode>[targetCase.mode]);
    expect(readCount, 1);
    expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
    expect(
      tester.state(find.byType(SyllabusCatalogScreen)),
      same(catalogState),
    );
    expect(
      tester.state<NavigatorState>(find.byType(Navigator)),
      same(navigatorState),
    );
    expectCatalogFailureState(
      tester,
      themeCase: targetCase,
      reasonPrefix: '${themeCase.name} failure after theme change',
    );
    expectFailureAccessibleStatus(
      tester,
      reasonPrefix: '${themeCase.name} failure after theme change',
    );

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SyllabusCatalogScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Temario'), findsOneWidget);
    expect(readCount, 1);
  }

  testWidgets('home offers guided study and the independent syllabus', (
    tester,
  ) async {
    await tester.pumpWidget(const DrivingCoachApp());

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('DrivingCoach'), findsOneWidget);
    expect(find.text('Temario'), findsOneWidget);
    expect(find.text('Comenzar sesión'), findsOneWidget);
    expect(find.text('Planificación'), findsOneWidget);
    expect(find.byType(FilledButton), findsNWidgets(2));
    expect(find.widgetWithText(FilledButton, 'Temario'), findsOneWidget);
    await tester.tap(find.text('Comenzar sesión'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('session-duration')), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.text('Planificación'));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsOneWidget);
    expect(find.byTooltip('Tema'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(ListView), findsNothing);
    expect(find.text('SECCIÓN 1'), findsNothing);
  });

  testWidgets('Temario opens the catalog with the real asset in order', (
    tester,
  ) async {
    await useViewport(tester, const Size(1000, 10000));
    final assetText = await openCatalog(tester);
    final expectedSections = await loadSyllabusCatalog(() async => assetText);

    expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);
    expectCatalogAppBar(tester, reasonPrefix: 'success');

    final renderedTexts = tester
        .widgetList<Text>(
          find.descendant(
            of: find.byType(ListView),
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data)
        .toList();

    final expectedTexts = <String>[
      for (final section in expectedSections) ...[
        section.label,
        section.heading,
        for (final topic in section.topics) ...['${topic.id}', topic.title],
      ],
    ];

    expect(expectedSections, hasLength(5));
    expect(expectedTexts, hasLength(86));
    expect(renderedTexts, expectedTexts);
  });

  testWidgets('loads the catalog once per screen visit across rebuilds', (
    tester,
  ) async {
    final assetText = await loadAssetText();
    var readCount = 0;
    late StateSetter rebuild;
    final themeMode = ValueNotifier<ThemeMode>(ThemeMode.system);
    addTearDown(themeMode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: DrivingCoachThemes.light,
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return SyllabusCatalogScreen(
              themeMode: themeMode,
              onThemeModeSelected: (_) {},
              readAsset: () async {
                readCount++;
                return assetText;
              },
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(readCount, 1);
    expect(find.text('SECCIÓN 1'), findsOneWidget);

    rebuild(() {});
    await tester.pump();
    expect(readCount, 1);
  });

  for (final _ThemeCase themeCase in _themeCases) {
    testWidgets(
      '${themeCase.name} pending state is visible and accessible, shows no '
      'rows, and survives resize and theme changes',
      (tester) async {
        useViewport(tester, const Size(1000, 10000));
        final assetText = await loadAssetText();
        final expectedSections = await loadSyllabusCatalog(
          () async => assetText,
        );
        final completer = Completer<String>();
        var readCount = 0;
        final writes = <ThemeMode>[];

        await tester.pumpWidget(
          DrivingCoachApp(
            initialThemeMode: themeCase.mode,
            writeThemeMode: (mode) async => writes.add(mode),
            readAsset: () {
              readCount++;
              return completer.future;
            },
          ),
        );
        await tester.tap(find.text('Temario'));
        await tester.pump();
        await pumpWhileAnimating(tester);

        expect(readCount, 1);
        expectPendingState(
          tester,
          themeCase: themeCase,
          reasonPrefix: '${themeCase.name} initial pending',
        );

        final catalogState = tester.state(find.byType(SyllabusCatalogScreen));
        final navigatorState = tester.state<NavigatorState>(
          find.byType(Navigator),
        );
        final semantics = tester.ensureSemantics();
        try {
          final statusFinder = find.bySemanticsLabel(_pendingStatus);
          expect(statusFinder, findsOneWidget);
          final SemanticsData statusData = tester
              .getSemantics(statusFinder)
              .getSemanticsData();
          expect(statusData.label, _pendingStatus);
          expect(statusData.flagsCollection.isLiveRegion, isTrue);
          expect(find.bySemanticsLabel('Tema'), findsOneWidget);
        } finally {
          semantics.dispose();
        }

        tester.view.physicalSize = const Size(320, 10000);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(readCount, 1);
        expectPendingState(
          tester,
          themeCase: themeCase,
          reasonPrefix: '${themeCase.name} narrow pending',
        );
        expect(
          tester.state(find.byType(SyllabusCatalogScreen)),
          same(catalogState),
        );

        tester.view.physicalSize = const Size(1000, 10000);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expectPendingState(
          tester,
          themeCase: themeCase,
          reasonPrefix: '${themeCase.name} resized wide pending',
        );

        await tester.tap(find.byTooltip('Tema'));
        await tester.pump();
        await pumpWhileAnimating(tester);
        for (final label in const ['System', 'Light', 'Dark']) {
          expect(find.widgetWithText(MenuItemButton, label), findsOneWidget);
        }
        final targetCase = themeCase.mode == ThemeMode.light
            ? _themeCases.firstWhere((c) => c.mode == ThemeMode.dark)
            : _themeCases.firstWhere((c) => c.mode == ThemeMode.light);
        final targetLabel = targetCase.mode == ThemeMode.dark
            ? 'Dark'
            : 'Light';
        await tester.tap(find.widgetWithText(MenuItemButton, targetLabel));
        await tester.pump();
        await pumpWhileAnimating(tester);

        expect(writes, <ThemeMode>[targetCase.mode]);
        expect(readCount, 1);
        expect(
          tester.state(find.byType(SyllabusCatalogScreen)),
          same(catalogState),
        );
        expect(
          tester.state<NavigatorState>(find.byType(Navigator)),
          same(navigatorState),
        );
        expectPendingState(
          tester,
          themeCase: targetCase,
          reasonPrefix: '${themeCase.name} pending after theme change',
        );

        completer.complete(assetText);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(readCount, 1);
        expect(tester.takeException(), isNull);
        expect(
          tester.state(find.byType(SyllabusCatalogScreen)),
          same(catalogState),
        );
        expect(find.byType(Card), findsNWidgets(5));
        final renderedTexts = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(ListView),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data)
            .toList();
        expect(renderedTexts, expectedCatalogTexts(expectedSections));
        expect(
          Theme.of(tester.element(find.byType(ListView))).brightness,
          targetCase.brightness,
        );
      },
    );

    testWidgets(
      '${themeCase.name} back works while loading and a revisit reads once '
      'for the new visit',
      (tester) async {
        useViewport(tester, const Size(1000, 10000));
        final assetText = await loadAssetText();
        final expectedSections = await loadSyllabusCatalog(
          () async => assetText,
        );
        final completers = <Completer<String>>[];
        var readCount = 0;

        await tester.pumpWidget(
          DrivingCoachApp(
            initialThemeMode: themeCase.mode,
            writeThemeMode: (_) async {},
            readAsset: () {
              readCount++;
              final completer = Completer<String>();
              completers.add(completer);
              return completer.future;
            },
          ),
        );
        await tester.tap(find.text('Temario'));
        await tester.pump();
        await pumpWhileAnimating(tester);

        expect(readCount, 1);
        expectPendingState(
          tester,
          themeCase: themeCase,
          reasonPrefix: '${themeCase.name} first pending visit',
        );

        await tester.tap(find.byTooltip('Back'));
        await tester.pump();
        await pumpWhileAnimating(tester);
        expect(find.byType(SyllabusCatalogScreen), findsNothing);
        expect(find.byType(HomeScreen), findsOneWidget);
        expect(readCount, 1);

        await tester.tap(find.text('Temario'));
        await tester.pump();
        await pumpWhileAnimating(tester);
        expect(readCount, 2);
        expectPendingState(
          tester,
          themeCase: themeCase,
          reasonPrefix: '${themeCase.name} revisited pending visit',
        );

        completers[1].complete(assetText);
        await tester.pump();
        await tester.pumpAndSettle();
        expect(readCount, 2);
        expect(find.byType(Card), findsNWidgets(5));
        final renderedTexts = tester
            .widgetList<Text>(
              find.descendant(
                of: find.byType(ListView),
                matching: find.byType(Text),
              ),
            )
            .map((text) => text.data)
            .toList();
        expect(renderedTexts, expectedCatalogTexts(expectedSections));
      },
    );
  }

  testWidgets('constrained viewport wraps long titles and reaches lesson 38', (
    tester,
  ) async {
    final viewport = const Size(320, 480);
    await useViewport(tester, viewport);
    await openCatalog(tester);

    expect(find.text('Comportamiento en caso de accidente'), findsNothing);
    expect(find.text('38'), findsNothing);

    const longTitle =
        'Maniobras de incorporación a la circulación y desplazamientos '
        'laterales';
    final longTitleFinder = find.text(longTitle);
    await tester.scrollUntilVisible(
      longTitleFinder,
      200,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();

    expect(longTitleFinder, findsOneWidget);
    final longTitleWidget = tester.widget<Text>(longTitleFinder);
    expect(longTitleWidget.data, longTitle);
    expect(longTitleWidget.maxLines, isNull);
    expect(longTitleWidget.softWrap, isNot(false));
    expect(longTitleWidget.overflow, isNot(TextOverflow.ellipsis));
    final longTitleRender = tester.renderObject<RenderParagraph>(
      longTitleFinder,
    );
    expect(longTitleRender.didExceedMaxLines, isFalse);
    expect(
      tester.getSize(longTitleFinder).height,
      greaterThan(tester.getSize(find.text('26')).height),
    );

    final lastTitleFinder = find.text('Comportamiento en caso de accidente');
    await tester.scrollUntilVisible(
      lastTitleFinder,
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();

    expect(lastTitleFinder, findsOneWidget);
    expect(find.text('38'), findsOneWidget);
    final lastRect = tester.getRect(lastTitleFinder);
    expect(lastRect.top, greaterThanOrEqualTo(0));
    expect(lastRect.bottom, lessThanOrEqualTo(viewport.height));
  });

  for (final _ThemeCase themeCase in _themeCases) {
    group('${themeCase.name} appearance catalog load failures', () {
      testWidgets('missing asset shows the short error and allows back', (
        tester,
      ) async {
        final bundle = _TestAssetBundle();

        await expectCatalogErrorAndBack(
          tester,
          themeCase,
          () => readSyllabusCatalogAsset(bundle: bundle),
        );
      });

      testWidgets(
        'unreadable existing asset shows the short error and allows back',
        (tester) async {
          final bundle = _TestAssetBundle(
            entries: {syllabusCatalogAssetPath: validAssetText},
            loadError: Exception('simulated read error'),
          );

          await expectCatalogErrorAndBack(
            tester,
            themeCase,
            () => readSyllabusCatalogAsset(bundle: bundle),
          );
        },
      );

      testWidgets('malformed JSON shows the short error and allows back', (
        tester,
      ) async {
        final trimmed = validAssetText.trimRight();
        final truncated = trimmed.substring(0, trimmed.length - 1);

        await expectCatalogErrorAndBack(
          tester,
          themeCase,
          () async => truncated,
        );
      });

      testWidgets('empty text shows the short error and allows back', (
        tester,
      ) async {
        await expectCatalogErrorAndBack(tester, themeCase, () async => '');
      });

      testWidgets(
        'decoded empty catalog shows the short error and allows back',
        (tester) async {
          await expectCatalogErrorAndBack(
            tester,
            themeCase,
            () async => jsonEncode({'sections': []}),
          );
        },
      );

      testWidgets('missing identifier shows the short error and allows back', (
        tester,
      ) async {
        final catalog = catalogCopy();
        topicAt(catalog, 0, 0).remove('id');

        await expectCatalogErrorAndBack(
          tester,
          themeCase,
          () async => jsonEncode(catalog),
        );
      });

      testWidgets('missing title shows the short error and allows back', (
        tester,
      ) async {
        final catalog = catalogCopy();
        topicAt(catalog, 0, 0).remove('title');

        await expectCatalogErrorAndBack(
          tester,
          themeCase,
          () async => jsonEncode(catalog),
        );
      });

      testWidgets('blank title shows the short error and allows back', (
        tester,
      ) async {
        final catalog = catalogCopy();
        topicAt(catalog, 2, 1)['title'] = ' \t ';

        await expectCatalogErrorAndBack(
          tester,
          themeCase,
          () async => jsonEncode(catalog),
        );
      });

      testWidgets(
        'duplicate identifier shows the short error and allows back',
        (tester) async {
          final catalog = catalogCopy();
          topicAt(catalog, 0, 1)['id'] = 1;

          await expectCatalogErrorAndBack(
            tester,
            themeCase,
            () async => jsonEncode(catalog),
          );
        },
      );

      testWidgets(
        'valid 37-topic subset shows the short error and allows back',
        (tester) async {
          final catalog = catalogCopy();
          topicsOf(catalog, 4).removeLast();

          await expectCatalogErrorAndBack(
            tester,
            themeCase,
            () async => jsonEncode(catalog),
          );
        },
      );

      testWidgets(
        'failed visit can be revisited and starts the loader once for the '
        'new visit',
        (tester) async {
          useViewport(tester, const Size(1000, 10000));
          final assetText = await loadAssetText();
          final secondVisit = Completer<String>();
          var readCount = 0;

          await tester.pumpWidget(
            DrivingCoachApp(
              initialThemeMode: themeCase.mode,
              writeThemeMode: (_) async {},
              readAsset: () async {
                readCount++;
                if (readCount == 1) {
                  throw StateError('missing catalog');
                }
                return await secondVisit.future;
              },
            ),
          );
          await tester.tap(find.text('Temario'));
          await tester.pumpAndSettle();

          expect(readCount, 1);
          expectCatalogFailureState(
            tester,
            themeCase: themeCase,
            reasonPrefix: '${themeCase.name} first failed visit',
          );

          await tester.tap(find.byTooltip('Back'));
          await tester.pumpAndSettle();
          expect(find.byType(HomeScreen), findsOneWidget);
          expect(readCount, 1);

          await tester.tap(find.text('Temario'));
          await tester.pump();
          await pumpWhileAnimating(tester);

          expect(readCount, 2);
          expectPendingState(
            tester,
            themeCase: themeCase,
            reasonPrefix: '${themeCase.name} revisited pending visit',
          );

          secondVisit.complete(assetText);
          await tester.pump();
          await tester.pumpAndSettle();

          expect(readCount, 2);
          expect(find.byType(Card), findsNWidgets(5));
          expect(find.text(_errorMessage), findsNothing);
          expect(find.text(_pendingStatus), findsNothing);
        },
      );
    });
  }
}
