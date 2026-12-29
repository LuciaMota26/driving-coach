import 'dart:async';

import 'package:driving_coach/learning_progress.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/progress_controller.dart';
import 'package:driving_coach/syllabus_catalog.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ConceptInventory inventory;
  late String catalog;
  late TopicDetail detail;
  late TopicDetail detail2;
  late ConceptKey first;
  late ConceptKey second;
  final topicAssets = <int, String>{};
  var selectedTopic = 1;

  setUpAll(() async {
    catalog = await readSyllabusCatalogAsset();
    inventory = await loadConceptInventory();
    for (final id in [1, 2]) {
      topicAssets[id] = await readTopicDetailAsset(topicId: id);
    }
    detail = await loadTopicDetail(
      () async => topicAssets[1]!,
      expectedTopicId: 1,
    );
    detail2 = await loadTopicDetail(
      () async => topicAssets[2]!,
      expectedTopicId: 2,
    );
    first = conceptKeys(detail).first;
    second = conceptKeys(detail2).first;
  });

  Finder selector(ConceptKey key) =>
      find.byKey(ValueKey('assessment-${key.topicId}-${key.conceptId}'));
  Finder summary(String key, String label) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.text(label),
  );

  Future<void> start(
    WidgetTester tester,
    ProgressController controller, {
    ThemeMode mode = ThemeMode.light,
  }) async {
    selectedTopic = 1;
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      DrivingCoachApp(
        initialThemeMode: mode,
        readAsset: () async => catalog,
        readTopicAsset: () async => topicAssets[selectedTopic]!,
        writeThemeMode: (_) async {},
        progressController: controller,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openCatalog(WidgetTester tester) =>
      tapVisible(tester, find.widgetWithText(FilledButton, 'Temario'));
  Future<void> openTopic(WidgetTester tester, int id) async {
    selectedTopic = id;
    await tapVisible(tester, find.byKey(ValueKey('lesson-action-$id')));
  }

  Future<void> openFirstSection(WidgetTester tester) =>
      tapVisible(tester, find.byKey(const ValueKey('topic-section-0')));

  Future<void> back(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.arrow_back).hitTestable());
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, ConceptKey key, String value) async {
    await tapVisible(tester, selector(key));
    await tester.tap(find.widgetWithText(PopupMenuItem<ConceptState>, value));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'navigation never marks a concept; ratings update all summaries and persist between visits',
    (tester) async {
      ProgressSnapshot saved = {};
      final controller = ProgressController(
        readProgress: () async => saved,
        writeProgress: (next) async {
          saved = next;
        },
        readInventory: () async => inventory,
      );
      await start(tester, controller);
      expect(
        summary('home-mastery', '0 de 253 dominados (manual)'),
        findsOneWidget,
      );
      await openCatalog(tester);
      final total1 = conceptKeys(detail).length;
      final total2 = conceptKeys(detail2).length;
      expect(
        summary('catalog-mastery-1', '0 de $total1 dominados (manual)'),
        findsOneWidget,
      );
      await openTopic(tester, 1);
      expect(
        summary('topic-mastery', '0 de $total1 dominados (manual)'),
        findsOneWidget,
      );
      await openFirstSection(tester);
      expect(saved, isEmpty);
      await choose(tester, first, 'Dominado');
      expect(saved[first]?.state, ConceptState.mastered);
      expect(
        summary('topic-mastery', '1 de $total1 dominados (manual)'),
        findsOneWidget,
      );
      expect(
        find.descendant(of: selector(first), matching: find.text('Dominado')),
        findsOneWidget,
      );
      await back(tester);
      expect(
        summary('catalog-mastery-1', '1 de $total1 dominados (manual)'),
        findsOneWidget,
      );
      await openTopic(tester, 2);
      await openFirstSection(tester);
      await choose(tester, second, 'En aprendizaje');
      expect(saved[second]?.state, ConceptState.learning);
      expect(
        summary('topic-mastery', '0 de $total2 dominados (manual)'),
        findsOneWidget,
      );
      expect(summary('topic-mastery', '1 en aprendizaje'), findsOneWidget);
      await back(tester);
      await back(tester);
      expect(
        summary('home-mastery', '1 de 253 dominados (manual)'),
        findsOneWidget,
      );
      await openCatalog(tester);
      await openTopic(tester, 1);
      await openFirstSection(tester);
      await choose(tester, first, 'Sin estudiar');
      expect(saved.keys, [second]);
      await back(tester);
      await back(tester);
      expect(
        summary('home-mastery', '0 de 253 dominados (manual)'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'dark theme and narrowing preserve the active section and selector; Escape dismisses menu',
    (tester) async {
      final controller = ProgressController(
        readProgress: () async => {},
        writeProgress: (_) async {},
        readInventory: () async => inventory,
      );
      await start(tester, controller, mode: ThemeMode.dark);
      await openCatalog(tester);
      await openTopic(tester, 1);
      await openFirstSection(tester);
      await choose(tester, first, 'En aprendizaje');
      tester.view.physicalSize = const Size(560, 850);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('topic-section-selector')),
        findsOneWidget,
      );
      expect(selector(first), findsOneWidget);
      expect(
        find.descendant(
          of: selector(first),
          matching: find.text('En aprendizaje'),
        ),
        findsOneWidget,
      );
      await tapVisible(tester, selector(first));
      expect(find.byType(PopupMenuItem<ConceptState>), findsNWidgets(3));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuItem<ConceptState>), findsNothing);
      tester.view.physicalSize = const Size(1200, 900);
      await tester.pumpAndSettle();
      expect(selector(first), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'read failure hides all counts and disables assessment without blocking the lesson',
    (tester) async {
      final controller = ProgressController(
        readProgress: () async => throw const FormatException('bad file'),
        writeProgress: (_) async => fail('Unexpected write'),
        readInventory: () async => inventory,
      );
      await start(tester, controller);
      expect(
        summary('home-mastery', 'No se pudo cargar el progreso.'),
        findsOneWidget,
      );
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await openCatalog(tester);
      expect(find.text('No se pudo cargar el progreso.'), findsOneWidget);
      await openTopic(tester, 1);
      await openFirstSection(tester);
      expect(
        find.text(detail.sections.first.concepts.first.heading),
        findsOneWidget,
      );
      expect(
        tester.widget<PopupMenuButton<ConceptState>>(selector(first)).enabled,
        isFalse,
      );
      expect(
        find.text('0 de ${conceptKeys(detail).length} dominados (manual)'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'pending save disables controls, failure retains state, retry works',
    (tester) async {
      final pending = Completer<void>();
      var writes = 0;
      final controller = ProgressController(
        readProgress: () async => {},
        writeProgress: (_) async {
          if (++writes == 1) await pending.future;
        },
        readInventory: () async => inventory,
      );
      await start(tester, controller);
      await openCatalog(tester);
      await openTopic(tester, 1);
      await openFirstSection(tester);
      await choose(tester, first, 'Dominado');
      expect(
        tester.widget<PopupMenuButton<ConceptState>>(selector(first)).enabled,
        isFalse,
      );
      expect(
        find.descendant(
          of: selector(first),
          matching: find.text('Sin estudiar'),
        ),
        findsOneWidget,
      );
      pending.completeError(StateError('blocked'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<PopupMenuButton<ConceptState>>(selector(first)).enabled,
        isTrue,
      );
      expect(
        summary(
          'topic-mastery',
          'No se pudo guardar la valoración. Inténtalo de nuevo.',
        ),
        findsOneWidget,
      );
      expect(controller.stateFor(first), ConceptState.unseen);
      await choose(tester, first, 'Dominado');
      expect(controller.stateFor(first), ConceptState.mastered);
    },
  );
}
