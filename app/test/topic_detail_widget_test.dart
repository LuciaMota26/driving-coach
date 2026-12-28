import 'dart:async';
import 'dart:convert';

import 'package:driving_coach/main.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/syllabus_catalog_screen.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:driving_coach/topic_detail_screen.dart';
import 'package:driving_coach/learning_blocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const action = ValueKey('lesson-action-1');
const sidebar = ValueKey('topic-sidebar');
const selector = ValueKey('topic-section-selector');
const section0 = ValueKey('topic-section-0');
const section1 = ValueKey('topic-section-1');
const readingScroll = ValueKey('topic-reading-scroll');

void main() {
  late String catalogText;
  late String content;
  late TopicDetail detail;
  final published = <int, String>{};
  setUpAll(() async {
    catalogText = await readSyllabusCatalogAsset();
    for (final id in availableTopicIds) {
      published[id] = await readTopicDetailAsset(topicId: id);
    }
    content = published[1]!;
    detail = await loadTopicDetail(() async => content, expectedTopicId: 1);
  });

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(1200, 800),
    ThemeMode mode = ThemeMode.light,
    Future<String> Function()? readCatalog,
    Future<String> Function()? readTopic,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      DrivingCoachApp(
        initialThemeMode: mode,
        writeThemeMode: (_) async {},
        readAsset: readCatalog ?? () async => catalogText,
        readTopicAsset: readTopic ?? () async => content,
      ),
    );
    final entry = find.widgetWithText(FilledButton, 'Temario');
    await tester.ensureVisible(entry);
    await tester.tap(entry);
    await tester.pumpAndSettle();
  }

  Future<void> openTopic(WidgetTester tester, {bool settle = true}) async {
    await tester.ensureVisible(find.byKey(action));
    await tester.tap(find.byKey(action));
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  }

  Future<void> back(WidgetTester tester) async {
    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    final button = find.descendant(
      of: find.byWidget(appBar),
      matching: find.byIcon(Icons.arrow_back),
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Future<void> changeTheme(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('Tema'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(MenuItemButton, label));
    await tester.pumpAndSettle();
  }

  testWidgets('catalog opens all lessons and returns to same visit', (
    tester,
  ) async {
    var reads = 0;
    await start(
      tester,
      readCatalog: () async {
        reads++;
        return catalogText;
      },
    );
    expect(find.byKey(action), findsOneWidget);
    expect(availableTopicIds, equals({for (var id = 1; id <= 38; id++) id}));
    await openTopic(tester);
    expect(find.byType(TopicDetailScreen), findsOneWidget);
    expect(find.text(detail.overview), findsOneWidget);
    expect(find.byKey(sidebar), findsOneWidget);
    await back(tester);
    expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
    expect(reads, 1);
    expect(FocusManager.instance.primaryFocus?.debugLabel, 'Lesson 1 action');
  });

  testWidgets('each published catalog row opens its own content', (
    tester,
  ) async {
    var selected = 1;
    await start(tester, readTopic: () async => published[selected]!);
    for (final id in availableTopicIds) {
      selected = id;
      final data = await loadTopicDetail(
        () async => published[id]!,
        expectedTopicId: id,
      );
      final entry = find.byKey(ValueKey('lesson-action-$id'));
      await tester.scrollUntilVisible(
        entry,
        350,
        scrollable: find.descendant(
          of: find.byType(SyllabusCatalogScreen),
          matching: find.byType(Scrollable),
        ),
      );
      // The scroll offset can change immediately while layout still has
      // the previous position (especially when switching columns).
      await tester.pumpAndSettle();
      expect(entry.hitTestable(), findsOneWidget, reason: 'Lesson $id');
      await tester.tap(entry.hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Tema $id'), findsOneWidget);
      expect(find.text(data.overview), findsOneWidget);
      await back(tester);
    }
  });

  testWidgets('keyboard activation and sidebar navigation', (tester) async {
    await start(tester);
    final ink = tester.widget<InkWell>(find.byKey(action));
    ink.focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(TopicDetailScreen), findsOneWidget);
    await tester.tap(find.byKey(section0));
    await tester.pumpAndSettle();
    expect(
      find.text(detail.sections.first.concepts.first.blocks.first.text!),
      findsOneWidget,
    );
    expect(find.text(detail.overview), findsNothing);
    await tester.tap(find.byKey(section1));
    await tester.pumpAndSettle();
    expect(
      find.text(detail.sections[1].concepts.first.blocks.first.text!),
      findsOneWidget,
    );
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('navigation stays selected on resize and ${mode.name}', (
      tester,
    ) async {
      var reads = 0;
      await start(
        tester,
        mode: mode,
        readTopic: () async {
          reads++;
          return content;
        },
      );
      await openTopic(tester);
      await tester.tap(find.byKey(section0));
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(320, 720);
      await tester.pumpAndSettle();
      expect(find.byKey(sidebar), findsNothing);
      expect(find.byKey(selector), findsOneWidget);
      await tester.ensureVisible(find.byKey(selector));
      await tester.tap(find.byKey(selector));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(section1));
      await tester.pumpAndSettle();
      expect(
        find.text(detail.sections[1].concepts.first.blocks.first.text!),
        findsOneWidget,
      );
      tester.view.physicalSize = const Size(1200, 800);
      await tester.pumpAndSettle();
      expect(find.byKey(sidebar), findsOneWidget);
      expect(
        find.text(detail.sections[1].concepts.first.blocks.first.text!),
        findsOneWidget,
      );
      expect(reads, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('theme switches in place without rereading', (tester) async {
    var reads = 0;
    await start(
      tester,
      readTopic: () async {
        reads++;
        return content;
      },
    );
    await openTopic(tester);
    await tester.tap(find.byKey(section0));
    await tester.pumpAndSettle();
    await changeTheme(tester, 'Dark');
    expect(
      Theme.of(tester.element(find.byType(TopicDetailScreen))).brightness,
      Brightness.dark,
    );
    expect(
      find.text(detail.sections.first.concepts.first.blocks.first.text!),
      findsOneWidget,
    );
    expect(reads, 1);
  });

  testWidgets('pending read keeps Back and theme while no content is shown', (
    tester,
  ) async {
    final pending = Completer<String>();
    await start(tester, readTopic: () => pending.future);
    await openTopic(tester, settle: false);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(detail.overview), findsNothing);
    final detailScreen = find.byType(TopicDetailScreen);
    expect(detailScreen, findsOneWidget);
    expect(
      find.descendant(of: detailScreen, matching: find.byTooltip('Tema')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: detailScreen,
        matching: find.byIcon(Icons.arrow_back),
      ),
      findsOneWidget,
    );
    pending.complete(content);
    await tester.pumpAndSettle();
    expect(find.text(detail.overview), findsOneWidget);
  });

  for (final invalid in ['not JSON', '{}']) {
    testWidgets('invalid content shows a safe error: $invalid', (tester) async {
      await start(tester, readTopic: () async => invalid);
      await openTopic(tester);
      expect(find.text('No se pudo cargar el tema.'), findsOneWidget);
      expect(find.text(detail.overview), findsNothing);
      expect(find.byKey(sidebar), findsNothing);
      await back(tester);
      expect(find.byType(SyllabusCatalogScreen), findsOneWidget);
    });
  }

  testWidgets(
    'all teaching blocks render, table reflows and labels reveal explanations',
    (tester) async {
      final data = jsonDecode(content) as Map<String, dynamic>;
      final section = (data['sections'] as List).first as Map<String, dynamic>;
      final concept =
          (section['concepts'] as List).first as Map<String, dynamic>;
      section['concepts'] = [concept];
      concept['blocks'] = [
        {'type': 'text', 'text': 'Plain text'},
        {
          'type': 'points',
          'title': 'Key points',
          'items': ['Item A', 'Item B'],
        },
        {'type': 'example', 'title': 'Example', 'text': 'Example text'},
        {'type': 'note', 'title': 'Note', 'text': 'Note text'},
        {
          'type': 'table',
          'title': 'Comparison',
          'columns': ['Column A', 'Column B'],
          'rows': [
            ['Cell A', 'Cell B'],
          ],
        },
        {
          'type': 'diagram',
          'title': 'Diagram',
          'description': 'Description',
          'labels': [
            {'label': 'Part', 'explanation': 'Explanation'},
          ],
        },
      ];
      final synthetic = jsonEncode(data);
      await start(
        tester,
        size: const Size(320, 720),
        readTopic: () async => synthetic,
      );
      await openTopic(tester);
      await tester.tap(find.byKey(selector));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(section0));
      await tester.pumpAndSettle();
      expect(find.byType(LearningBlockView), findsNWidgets(6));
      final bullet = find.text('•').first;
      final item = find.text('Item A');
      // Read the first-line baseline through an independent TextPainter.
      // RenderBox.getDistanceToBaseline is only valid during layout/paint.
      double globalBaseline(Finder finder) {
        final richText = find.descendant(
          of: finder,
          matching: find.byType(RichText),
        );
        expect(richText, findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(richText);
        final painter = TextPainter(
          text: paragraph.text,
          textDirection: paragraph.textDirection,
          textAlign: paragraph.textAlign,
          textScaler: paragraph.textScaler,
          locale: paragraph.locale,
          strutStyle: paragraph.strutStyle,
          textWidthBasis: paragraph.textWidthBasis,
          textHeightBehavior: paragraph.textHeightBehavior,
        )..layout(maxWidth: paragraph.size.width);
        final baseline = painter.computeLineMetrics().first.baseline;
        painter.dispose();
        return tester.getTopLeft(richText).dy + baseline;
      }

      expect(globalBaseline(bullet), closeTo(globalBaseline(item), 0.1));
      expect(find.text('Cell A'), findsOneWidget);
      expect(find.byType(Table), findsNothing);
      expect(find.text('Explanation'), findsNothing);
      await tester.ensureVisible(find.text('Part'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Part'));
      await tester.pumpAndSettle();
      expect(find.text('Explanation'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
