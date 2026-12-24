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
    await tester.tap(find.text('Temario'));
    await tester.pumpAndSettle();
    return assetText;
  }

  Future<void> expectCatalogErrorAndBack(
    WidgetTester tester,
    Future<String> Function() reader,
  ) async {
    await tester.pumpWidget(DrivingCoachApp(readAsset: reader));
    await tester.tap(find.text('Temario'));
    await tester.pumpAndSettle();

    expect(find.text('No se pudo cargar el temario.'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(ListView), findsNothing);
    for (final label in const [
      'SECCIÓN 1',
      'SECCIÓN 2',
      'SECCIÓN 3',
      'SECCIÓN 4',
      'SECCIÓN 5',
    ]) {
      expect(find.text(label), findsNothing);
    }
    expect(
      find.text('CONCEPTOS BÁSICOS Y NORMAS DE CIRCULACIÓN'),
      findsNothing,
    );
    expect(find.text('Conceptos básicos'), findsNothing);
    expect(find.text('1.'), findsNothing);
    expect(find.text('Comportamiento en caso de accidente'), findsNothing);
    expect(find.text('38.'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('Reintentar'), findsNothing);
    expect(find.byTooltip('Back'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SyllabusCatalogScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Temario'), findsOneWidget);
  }

  testWidgets('home appears first with only the syllabus feature action', (
    tester,
  ) async {
    await tester.pumpWidget(const DrivingCoachApp());

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('DrivingCoach'), findsOneWidget);
    expect(find.text('Temario'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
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
        for (final topic in section.topics) ...['${topic.id}.', topic.title],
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

  testWidgets('constrained viewport wraps long titles and reaches lesson 38', (
    tester,
  ) async {
    final viewport = const Size(320, 480);
    await useViewport(tester, viewport);
    await openCatalog(tester);

    expect(find.text('Comportamiento en caso de accidente'), findsNothing);
    expect(find.text('38.'), findsNothing);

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
      greaterThan(tester.getSize(find.text('26.')).height),
    );

    final lastTitleFinder = find.text('Comportamiento en caso de accidente');
    await tester.scrollUntilVisible(
      lastTitleFinder,
      300,
      scrollable: find.byType(Scrollable),
    );
    await tester.pumpAndSettle();

    expect(lastTitleFinder, findsOneWidget);
    expect(find.text('38.'), findsOneWidget);
    final lastRect = tester.getRect(lastTitleFinder);
    expect(lastRect.top, greaterThanOrEqualTo(0));
    expect(lastRect.bottom, lessThanOrEqualTo(viewport.height));
  });

  group('catalog load failures', () {
    testWidgets('missing asset shows the short error and allows back', (
      tester,
    ) async {
      final bundle = _TestAssetBundle();

      await expectCatalogErrorAndBack(
        tester,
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
          () => readSyllabusCatalogAsset(bundle: bundle),
        );
      },
    );

    testWidgets('malformed JSON shows the short error and allows back', (
      tester,
    ) async {
      final trimmed = validAssetText.trimRight();
      final truncated = trimmed.substring(0, trimmed.length - 1);

      await expectCatalogErrorAndBack(tester, () async => truncated);
    });

    testWidgets('empty text shows the short error and allows back', (
      tester,
    ) async {
      await expectCatalogErrorAndBack(tester, () async => '');
    });

    testWidgets('decoded empty catalog shows the short error and allows back', (
      tester,
    ) async {
      await expectCatalogErrorAndBack(
        tester,
        () async => jsonEncode({'sections': []}),
      );
    });

    testWidgets('missing identifier shows the short error and allows back', (
      tester,
    ) async {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0).remove('id');

      await expectCatalogErrorAndBack(tester, () async => jsonEncode(catalog));
    });

    testWidgets('missing title shows the short error and allows back', (
      tester,
    ) async {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0).remove('title');

      await expectCatalogErrorAndBack(tester, () async => jsonEncode(catalog));
    });

    testWidgets('blank title shows the short error and allows back', (
      tester,
    ) async {
      final catalog = catalogCopy();
      topicAt(catalog, 2, 1)['title'] = ' \t ';

      await expectCatalogErrorAndBack(tester, () async => jsonEncode(catalog));
    });

    testWidgets('duplicate identifier shows the short error and allows back', (
      tester,
    ) async {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 1)['id'] = 1;

      await expectCatalogErrorAndBack(tester, () async => jsonEncode(catalog));
    });

    testWidgets('valid 37-topic subset shows the short error and allows back', (
      tester,
    ) async {
      final catalog = catalogCopy();
      topicsOf(catalog, 4).removeLast();

      await expectCatalogErrorAndBack(tester, () async => jsonEncode(catalog));
    });
  });
}
