import 'package:driving_coach/main.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/syllabus_catalog_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<String> loadAssetText() {
    rootBundle.evict(syllabusCatalogAssetPath);
    return readSyllabusCatalogAsset();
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

  testWidgets('home appears first with only the syllabus feature action', (
    tester,
  ) async {
    await tester.pumpWidget(const DrivingCoachApp());

    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Temario'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(TextButton), findsNothing);
    expect(find.byType(IconButton), findsNothing);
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

    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            rebuild = setState;
            return SyllabusCatalogScreen(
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
}
