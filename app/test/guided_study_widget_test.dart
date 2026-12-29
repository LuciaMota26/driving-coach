import 'dart:async';

import 'package:driving_coach/app_theme.dart';
import 'package:driving_coach/assessment_controller.dart';
import 'package:driving_coach/assessment_history.dart';
import 'package:driving_coach/guided_study_screen.dart';
import 'package:driving_coach/question_bank.dart';
import 'package:driving_coach/question_response.dart';
import 'package:driving_coach/study_resources.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StudyResources resources;
  final duration = find.byKey(const ValueKey('session-duration'));
  final prepare = find.byKey(const ValueKey('prepare-session'));
  final prompt = find.byKey(const ValueKey('question-prompt'));
  final submit = find.byKey(const ValueKey('submit-answer'));

  setUpAll(() async {
    resources = await loadStudyResources();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<ValueNotifier<ThemeMode>> open(
    WidgetTester tester,
    AssessmentController controller, {
    Future<StudyResources> Function()? read,
    Duration Function()? monotonicNow,
  }) async {
    tester.view.physicalSize = const Size(1100, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final theme = ValueNotifier(ThemeMode.light);
    await tester.pumpWidget(
      ValueListenableBuilder<ThemeMode>(
        valueListenable: theme,
        builder: (_, mode, child) => MaterialApp(
          theme: DrivingCoachThemes.light,
          darkTheme: DrivingCoachThemes.dark,
          themeMode: mode,
          themeAnimationDuration: Duration.zero,
          home: child,
        ),
        child: GuidedStudyScreen(
          assessment: controller,
          themeMode: theme,
          onThemeModeSelected: (mode) => theme.value = mode,
          readResources: read ?? () async => resources,
          monotonicNow: monotonicNow,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return theme;
  }

  void changeMinutes(WidgetTester tester, int minutes) {
    tester.widget<Slider>(duration).onChanged!(minutes.toDouble());
  }

  Future<void> disposeScreen(
    WidgetTester tester,
    AssessmentController controller,
    ValueNotifier<ThemeMode> theme,
  ) async {
    await tester.pumpWidget(const SizedBox.shrink());
    controller.dispose();
    theme.dispose();
  }

  testWidgets('duration threshold and actual pending preparation', (
    tester,
  ) async {
    final pending = Completer<StudyResources>();
    final controller = AssessmentController(
      readHistory: () async => [],
      writeHistory: (_) async {},
    );
    final theme = await open(tester, controller, read: () => pending.future);
    expect(tester.widget<Slider>(duration).value, 15);
    expect(tester.widget<Slider>(duration).divisions, 15);
    tester.widget<Slider>(duration).focusNode!.requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(tester.widget<Slider>(duration).value, 16);
    changeMinutes(tester, 19);
    await tester.pump();
    expect(find.text('Minisimulacro'), findsNothing);
    changeMinutes(tester, 20);
    await tester.pump();
    expect(find.text('Minisimulacro'), findsOneWidget);
    await tester.ensureVisible(prepare);
    await tester.tap(prepare);
    await tester.pump();
    expect(find.text('Preparando tu sesión…'), findsOneWidget);
    expect(prompt, findsNothing);
    pending.complete(resources);
    await tester.pumpAndSettle();
    expect(prompt, findsOneWidget);
    expect(find.textContaining('Minisimulacro ·'), findsOneWidget);
    expect(
      find.textContaining(
        '${resources.bank.coveredConcepts.length} evaluables de ${resources.conceptCount}',
      ),
      findsOneWidget,
    );
    for (final label in ['Básico', 'Intermedio', 'Avanzado', 'Dificultad']) {
      expect(find.text(label), findsNothing);
    }
    expect(find.textContaining('Dificultad:'), findsNothing);
    await disposeScreen(tester, controller, theme);
  });

  testWidgets('unreadable history prevents session without writing', (
    tester,
  ) async {
    var saves = 0;
    final controller = AssessmentController(
      readHistory: () async => throw const FormatException('bad history'),
      writeHistory: (_) async {
        saves++;
      },
    );
    final theme = await open(tester, controller);
    await tap(tester, prepare);
    expect(find.textContaining('No se pudo leer el historial'), findsOneWidget);
    expect(prompt, findsNothing);
    expect(saves, 0);
    await disposeScreen(tester, controller, theme);
  });

  testWidgets('recall scoring, save retry, pause, resize and partial recap', (
    tester,
  ) async {
    var clock = Duration.zero;
    var fail = true;
    AssessmentHistory saved = [];
    final controller = AssessmentController(
      readHistory: () async => saved,
      writeHistory: (next) async {
        if (fail) throw StateError('disk error');
        saved = next;
      },
    );
    final theme = await open(tester, controller, monotonicNow: () => clock);
    await tap(tester, prepare);
    final first = tester
        .widget<QuestionResponseView>(find.byType(QuestionResponseView))
        .question;
    expect(first.difficulty, QuestionDifficulty.basic);
    expect(find.textContaining('Minisimulacro ·'), findsNothing);
    if (first.format != QuestionFormat.ordering) {
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    }
    // The bank can start with any format. Dedicated widgets test the controls;
    // this case exercises saving, retry, pause and recap.
    tester
        .widget<QuestionResponseView>(find.byType(QuestionResponseView))
        .onChanged(first.answer);
    await tester.pumpAndSettle();
    await tap(tester, submit);
    expect(
      find.textContaining('No se pudo guardar la respuesta'),
      findsOneWidget,
    );
    expect(saved, isEmpty);
    expect(find.textContaining('Solución:'), findsNothing);
    fail = false;
    await tap(tester, submit);
    expect(saved.length, 1);
    expect(saved.single.phase, StudyPhase.recall);
    expect(find.textContaining('Solución:'), findsOneWidget);
    expect(find.text('Continuar'), findsOneWidget);
    clock = const Duration(seconds: 20);
    await tap(tester, find.text('Pausar'));
    expect(find.text('Sesión en pausa'), findsOneWidget);
    clock = const Duration(minutes: 2);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('0:20 / 15 min'), findsOneWidget);
    tester.view.physicalSize = const Size(420, 800);
    theme.value = ThemeMode.dark;
    await tester.pumpAndSettle();
    expect(find.text('0:20 / 15 min'), findsOneWidget);
    await tap(tester, find.text('Reanudar'));
    expect(tester.widget<Text>(prompt).data, first.prompt);
    expect(find.textContaining('Solución:'), findsOneWidget);
    await tap(tester, find.text('Terminar sesión'));
    await tap(tester, find.text('Continuar sesión'));
    expect(prompt, findsOneWidget);
    await tap(tester, find.text('Terminar sesión'));
    await tap(tester, find.text('Terminar'));
    expect(find.text('Sesión finalizada'), findsOneWidget);
    expect(saved.length, 1);
    expect(find.text('Fase parcial'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await disposeScreen(tester, controller, theme);
  });

  testWidgets(
    'long session reinforces before practice and delays exam feedback',
    (tester) async {
      var clock = Duration.zero;
      AssessmentHistory saved = [];
      final controller = AssessmentController(
        readHistory: () async => saved,
        writeHistory: (next) async {
          saved = next;
        },
      );
      final theme = await open(tester, controller, monotonicNow: () => clock);
      changeMinutes(tester, 20);
      await tester.pump();
      await tap(tester, prepare);
      // At a question boundary the elapsed phase budget advances, not mid-answer.
      clock = const Duration(minutes: 4);
      await tester.pump(const Duration(seconds: 1));
      expect(prompt, findsOneWidget);
      await tap(tester, find.text('Pasar sin responder'));
      expect(find.text('¿Omitir esta pregunta?'), findsOneWidget);
      await tap(tester, find.text('Volver a la pregunta'));
      expect(prompt, findsOneWidget);
      await tap(tester, find.text('Pasar sin responder'));
      await tap(tester, find.text('Omitir'));
      expect(
        find.text('Siguiente parte: Refuerzo de conceptos'),
        findsOneWidget,
      );
      expect(prompt, findsNothing);
      clock = const Duration(minutes: 4, seconds: 30);
      await tester.pump(const Duration(seconds: 1));
      await tap(tester, find.byKey(const ValueKey('continue-phase')));
      expect(find.text('4:00 / 20 min'), findsOneWidget);
      expect(find.text('Practicar'), findsOneWidget);
      expect(prompt, findsNothing);
      await tap(tester, find.text('Practicar'));
      expect(prompt, findsOneWidget);
      clock = const Duration(minutes: 14, seconds: 30);
      await tap(tester, find.text('Pasar sin responder'));
      await tap(tester, find.text('Omitir'));
      expect(find.text('Siguiente parte: Minisimulacro'), findsOneWidget);
      await tap(tester, find.byKey(const ValueKey('continue-phase')));
      expect(find.textContaining('Simulacro breve'), findsOneWidget);
      final question = tester
          .widget<QuestionResponseView>(find.byType(QuestionResponseView))
          .question;
      expect(question.examStyle, isTrue);
      await tap(
        tester,
        find.byKey(ValueKey('answer-${question.items.first.id}')),
      );
      await tap(tester, submit);
      expect(saved.single.phase, StudyPhase.simulation);
      expect(find.textContaining('Solución:'), findsNothing);
      // Finish by the target: show delayed feedback, no unsaved attempts scored wrong.
      clock = const Duration(minutes: 20, seconds: 30);
      await tap(tester, find.text('Pasar sin responder'));
      await tap(tester, find.text('Omitir'));
      expect(find.text('Sesión finalizada'), findsOneWidget);
      expect(find.textContaining('Solución:'), findsNothing);
      await tap(tester, find.byKey(const ValueKey('recap-simulation')));
      expect(find.textContaining('Solución:'), findsWidgets);
      expect(find.text('Omitida por ti'), findsOneWidget);
      expect(find.textContaining('no presentadas'), findsWidgets);
      expect(find.textContaining('Fuente:'), findsNothing);
      expect(saved.length, 1);
      await disposeScreen(tester, controller, theme);
    },
  );

  testWidgets(
    'only selected choices reveal green and red outcomes in both themes',
    (tester) async {
      final question = resources.bank.questions.firstWhere(
        (q) => q.format == QuestionFormat.multipleSelect,
      );
      final correct = (question.answer as SelectionAnswer).ids.first;
      final incorrect = question.items
          .firstWhere(
            (item) =>
                !(question.answer as SelectionAnswer).ids.contains(item.id),
          )
          .id;
      final response = SelectionAnswer([correct, incorrect]);
      for (final theme in [DrivingCoachThemes.light, DrivingCoachThemes.dark]) {
        for (final reveal in [false, true]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: theme,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: QuestionResponseView(
                    question: question,
                    response: response,
                    enabled: !reveal,
                    reveal: reveal,
                    onChanged: (_) {},
                  ),
                ),
              ),
            ),
          );
          final correctElement = tester.element(
            find.byKey(ValueKey('answer-$correct')),
          );
          final incorrectElement = tester.element(
            find.byKey(ValueKey('answer-$incorrect')),
          );
          final correctFill = correctElement
              .findAncestorWidgetOfExactType<Material>()!
              .color;
          final incorrectFill = incorrectElement
              .findAncestorWidgetOfExactType<Material>()!
              .color;
          if (reveal) {
            expect(correctFill, studyOutcomeFill(correctElement, true));
            expect(incorrectFill, studyOutcomeFill(incorrectElement, false));
            expect(correctFill, isNot(incorrectFill));
            expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
            expect(find.byIcon(Icons.cancel_outlined), findsOneWidget);
          } else {
            expect(correctFill, incorrectFill);
            expect(find.byIcon(Icons.check_circle_outline), findsNothing);
            expect(find.byIcon(Icons.cancel_outlined), findsNothing);
          }
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'matching and ordering controls produce objectively gradable responses',
    (tester) async {
      final matching = resources.bank.questions.firstWhere(
        (q) => q.format == QuestionFormat.matching,
      );
      final ordering = resources.bank.questions.firstWhere(
        (q) => q.format == QuestionFormat.ordering,
      );
      for (final question in [matching, ordering]) {
        var response = initialResponse(question);
        await tester.pumpWidget(
          MaterialApp(
            theme: DrivingCoachThemes.light,
            home: Scaffold(
              body: SingleChildScrollView(
                child: StatefulBuilder(
                  builder: (_, setLocal) => QuestionResponseView(
                    question: question,
                    response: response,
                    enabled: true,
                    onChanged: (next) => setLocal(() => response = next),
                  ),
                ),
              ),
            ),
          ),
        );
        if (question.format == QuestionFormat.matching) {
          expect(responseComplete(question, response), isFalse);
          for (final item in question.items) {
            final target = (question.answer as MatchingAnswer).pairs[item.id]!;
            final dropdown = find.byKey(ValueKey('match-${item.id}'));
            tester.widget<DropdownButton<String>>(dropdown).onChanged!(target);
            await tester.pump();
          }
          expect(gradeAnswer(question, response), isTrue);
        } else {
          final ids = (response as OrderingAnswer).ids;
          await tap(tester, find.byKey(ValueKey('down-${ids.first}')));
          expect((response as OrderingAnswer).ids[1], ids.first);
          expect(responseComplete(question, response), isTrue);
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
