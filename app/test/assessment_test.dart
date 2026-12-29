import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:driving_coach/assessment_controller.dart';
import 'package:driving_coach/assessment_history.dart';
import 'package:driving_coach/assessment_history_store.dart';
import 'package:driving_coach/learning_progress.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/question_bank.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TopicDetail topic;
  late TopicConcept concept;
  late ConceptKey key;
  late TopicDetailSource source;
  late QuestionBank bank;
  final date = DateTime.utc(2026, 12, 29, 12);
  const items = [
    {'id': 'a', 'text': 'A'},
    {'id': 'b', 'text': 'B'},
    {'id': 'c', 'text': 'C'},
  ];
  const targets = [
    {'id': 'x', 'text': 'X'},
    {'id': 'y', 'text': 'Y'},
    {'id': 'z', 'text': 'Z'},
  ];

  // Synthetic response fixtures; not real traffic questions or study content.
  Map<String, dynamic> row(
    String id,
    String format,
    Object answer, {
    bool exam = false,
    String difficulty = 'basic',
  }) => {
    'id': id,
    'topicId': topic.topicId,
    'conceptId': concept.id,
    'format': format,
    'prompt': 'Pregunta de prueba $id',
    'difficulty': difficulty,
    'items': items,
    if (format == 'matching') 'targets': targets,
    'answer': answer,
    'examStyle': exam,
    'explanation': 'Explicacion de prueba',
    'sourceId': source.id,
    'sourceUrl': source.url,
    'reviewDate': '2026-12-29',
  };

  QuestionBank decode(
    List<Map<String, dynamic>> rows, {
    Set<String> images = const {},
  }) => decodeQuestionBank(
    jsonEncode({'version': 1, 'questions': rows}),
    topics: {topic.topicId: topic},
    availableImages: images,
  );

  setUpAll(() async {
    topic = await loadTopicDetail(
      () => File('assets/topics/1.json').readAsString(),
      expectedTopicId: 1,
    );
    concept = topic.sections.first.concepts.first;
    key = (topicId: topic.topicId, conceptId: concept.id);
    source = topic.sources.firstWhere((s) => concept.sourceIds.contains(s.id));
    bank = decode([
      row('single', 'singleChoice', ['b'], exam: true),
      row('multiple', 'multipleSelect', ['a', 'c'], difficulty: 'intermediate'),
      row('matching', 'matching', {'a': 'z', 'b': 'x', 'c': 'y'}),
      row('ordering', 'ordering', ['c', 'a', 'b'], difficulty: 'advanced'),
    ]);
  });

  AssessmentAttempt attempt(
    String session,
    String question,
    bool correct, {
    StudyPhase phase = StudyPhase.recall,
    ConceptKey? otherKey,
    int seconds = 0,
  }) => AssessmentAttempt(
    sessionId: session,
    questionId: question,
    concept: otherKey ?? key,
    phase: phase,
    answeredAt: date.add(Duration(seconds: seconds)),
    correct: correct,
  );

  test('valid bank retains stable IDs, four formats and dynamic coverage', () {
    expect(bank.questions, hasLength(4));
    expect(bank.coveredConcepts, {key});
    expect(bank.forConcept(key), hasLength(4));
    expect(bank.questions.where((q) => q.examStyle).map((q) => q.id), [
      'single',
    ]);
    expect(bank.byId['single']!.sourceUrl, source.url);
    final visual = decode(
      [
        {
          ...row('visual', 'singleChoice', ['b']),
          'image': 'assets/illustrations/example.png',
          'imageDescription': 'Diagrama de prueba',
        },
      ],
      images: {'assets/illustrations/example.png'},
    );
    expect(visual.questions.single.imageDescription, 'Diagrama de prueba');
  });

  test('exact choice, set, mapping and order grading', () {
    expect(gradeAnswer(bank.byId['single']!, SelectionAnswer(['b'])), isTrue);
    expect(gradeAnswer(bank.byId['single']!, SelectionAnswer(['a'])), isFalse);
    expect(
      gradeAnswer(bank.byId['multiple']!, SelectionAnswer(['c', 'a'])),
      isTrue,
    );
    expect(
      gradeAnswer(bank.byId['multiple']!, SelectionAnswer(['a'])),
      isFalse,
    );
    expect(
      gradeAnswer(
        bank.byId['matching']!,
        MatchingAnswer({'c': 'y', 'a': 'z', 'b': 'x'}),
      ),
      isTrue,
    );
    expect(
      gradeAnswer(
        bank.byId['matching']!,
        MatchingAnswer({'a': 'x', 'b': 'z', 'c': 'y'}),
      ),
      isFalse,
    );
    expect(
      gradeAnswer(bank.byId['ordering']!, OrderingAnswer(['c', 'a', 'b'])),
      isTrue,
    );
    expect(
      gradeAnswer(bank.byId['ordering']!, OrderingAnswer(['a', 'b', 'c'])),
      isFalse,
    );
  });

  test('unanswered, foreign, incomplete, duplicate and wrong-type input cannot be graded', () {
    for (final (id, answer) in <(String, QuestionAnswer)>[
      ('single', SelectionAnswer([])),
      ('single', SelectionAnswer(['a', 'b'])),
      ('single', SelectionAnswer(['foreign'])),
      ('single', OrderingAnswer(['b'])),
      ('multiple', SelectionAnswer(['a', 'a'])),
      ('matching', MatchingAnswer({'a': 'z', 'b': 'x'})),
      ('matching', MatchingAnswer({'a': 'z', 'b': 'z', 'c': 'y'})),
      ('ordering', OrderingAnswer(['a', 'a', 'c'])),
      ('ordering', OrderingAnswer(['a', 'b'])),
    ]) {
      expect(
        () => gradeAnswer(bank.byId[id]!, answer),
        throwsFormatException,
        reason: id,
      );
    }
  });

  test(
    'bank validates entire input, canonical answers, sources and images',
    () {
      final valid = row('valid', 'singleChoice', ['b']);
      for (final invalid in [
        {...valid, 'id': 'Bad ID'},
        {...valid, 'topicId': 99},
        {...valid, 'conceptId': 'missing'},
        {...valid, 'prompt': ' '},
        {...valid, 'difficulty': 'impossible'},
        {...valid}..remove('difficulty'),
        {
          ...valid,
          'id': 'first-copy',
          'prompt': '  Pregunta de prueba FIRST  ',
        },
        {...valid, 'examStyle': true, 'items': items.take(2).toList()},
        {
          ...valid,
          'items': [items.first, items.first],
        },
        {
          ...valid,
          'answer': ['missing'],
        },
        {
          ...valid,
          'answer': ['a', 'b'],
        },
        {...valid, 'sourceId': 'missing'},
        {...valid, 'sourceUrl': 'https://example.invalid'},
        {...valid, 'reviewDate': '2026-02-31'},
        {
          ...valid,
          'image': 'assets/illustrations/missing.png',
          'imageDescription': 'missing',
        },
        {...valid, 'imageDescription': 'no image'},
        row('bad-multi', 'multipleSelect', ['a', 'b', 'c']),
        row('bad-multi', 'multipleSelect', ['a', 'c'], exam: true),
        row('bad-match', 'matching', {'a': 'x', 'b': 'x', 'c': 'z'}),
        row('bad-order', 'ordering', ['a', 'a', 'b']),
      ]) {
        expect(
          () => decode([
            row('first', 'singleChoice', ['a']),
            invalid,
          ]),
          throwsFormatException,
          reason: invalid.toString(),
        );
      }
      expect(() => decode([valid, valid]), throwsFormatException);
      expect(() => decode([]), throwsFormatException);
      expect(
        () => decodeQuestionBank(
          '{"version":2,"questions":[]}',
          topics: {1: topic},
        ),
        throwsFormatException,
      );
    },
  );

  test('aided practice and unknown historical IDs do not establish independent evidence', () {
    final history = [
      attempt('s1', 'single', true, phase: StudyPhase.reinforcement),
      attempt('s2', 'multiple', true, phase: StudyPhase.reinforcement),
      attempt('s3', 'obsolete', true),
      attempt('s4', 'single', true, otherKey: (topicId: 99, conceptId: 'old')),
    ];
    final evidence = evidenceFor(key, bank, history);
    expect(evidence.state, EvidenceState.notAssessed);
    expect(evidence.aidedCorrect, 2);
    expect(evidence.unaidedCorrect, 0);
    expect(evidence.lastReviewedAt, date);
    expect(evidence.lastUnaidedAt, isNull);
    expect(summarizeEvidence(bank, history).keys, [key]);
  });

  test('strong evidence requires different variants and sessions after the last unaided error', () {
    final a = attempt('s1', 'single', true);
    final b = attempt('s1', 'multiple', true);
    final c = attempt('s2', 'single', true);
    final wrong = attempt('s3', 'single', false, seconds: 1);
    final practice = attempt(
      's3',
      'matching',
      true,
      phase: StudyPhase.reinforcement,
    );
    final d = attempt('s4', 'multiple', true, seconds: 2);
    final e = attempt('s5', 'ordering', true, seconds: 3);
    EvidenceState state(AssessmentHistory h) => evidenceFor(key, bank, h).state;
    expect(state([]), EvidenceState.notAssessed);
    expect(state([a, b]), EvidenceState.consolidating);
    expect(state([a, c]), EvidenceState.consolidating);
    expect(state([a, b, c]), EvidenceState.consolidating);
    expect(state([a, e]), EvidenceState.strongEvidence);
    expect(state([a, b, c, wrong, practice]), EvidenceState.needsReinforcement);
    expect(state([a, b, c, wrong, practice, d]), EvidenceState.consolidating);
    final finalEvidence = evidenceFor(key, bank, [
      a,
      b,
      c,
      wrong,
      practice,
      d,
      e,
    ]);
    expect(finalEvidence.state, EvidenceState.strongEvidence);
    expect(finalEvidence.lastIncorrectAt, wrong.answeredAt);
    expect(finalEvidence.lastUnaidedAt, e.answeredAt);
    expect(finalEvidence.unaidedCorrect, 5);
  });

  test('difficulty advances on unaided success, regresses on repeated error and ignores aided practice', () {
    ConceptEvidence evidence(AssessmentHistory h) => evidenceFor(key, bank, h);
    final basic = attempt('s1', 'single', true);
    final intermediate = attempt('s2', 'multiple', true);
    final advanced = attempt('s3', 'ordering', true);
    final failed = attempt('s4', 'ordering', false);
    final failedAgain = attempt('s5', 'ordering', false);
    final easy = attempt('s6', 'single', true);
    final assisted = attempt(
      's7',
      'ordering',
      true,
      phase: StudyPhase.reinforcement,
    );
    expect(evidence([]).targetDifficulty, QuestionDifficulty.basic);
    expect(evidence([basic]).targetDifficulty, QuestionDifficulty.intermediate);
    expect(
      evidence([basic, intermediate]).targetDifficulty,
      QuestionDifficulty.advanced,
    );
    expect(
      evidence([basic, intermediate, advanced]).state,
      EvidenceState.strongEvidence,
    );
    expect(
      evidence([basic, intermediate, advanced, failed]).targetDifficulty,
      QuestionDifficulty.advanced,
    );
    expect(
      evidence([failed, failedAgain]).targetDifficulty,
      QuestionDifficulty.intermediate,
    );
    final afterEasy = evidence([failed, failedAgain, easy, assisted]);
    expect(afterEasy.state, EvidenceState.needsReinforcement);
    expect(afterEasy.targetDifficulty, QuestionDifficulty.intermediate);
    expect(
      evidence([failed, easy, assisted, attempt('s8', 'ordering', true)]).state,
      EvidenceState.strongEvidence,
    );
  });

  test('history codec preserves order, UTC, unknown keys and aided context; rejects duplicates', () {
    final original = [
      attempt('s1', 'single', false),
      attempt('s1', 'multiple', true, phase: StudyPhase.reinforcement),
      attempt(
        's2',
        'retired',
        true,
        otherKey: (topicId: 99, conceptId: 'retired-concept'),
      ),
    ];
    final restored = decodeAssessmentHistory(encodeAssessmentHistory(original));
    expect(restored.map((a) => a.key), original.map((a) => a.key));
    expect(restored[1].aided, isTrue);
    expect(restored.last.concept.topicId, 99);
    expect(restored.first.answeredAt, date);
    expect(restored.first.answeredAt.isUtc, isTrue);
    final item =
        (jsonDecode(encodeAssessmentHistory([original.first]))['attempts']
                    as List)
                .single
            as Map;
    for (final bad in [
      {...item, 'sessionId': ''},
      {...item, 'questionId': 'Bad ID'},
      {...item, 'topicId': 0},
      {...item, 'conceptId': ''},
      {...item, 'phase': 'unknown'},
      {...item, 'answeredAt': '2026-02-31T12:00:00.000Z'},
      {...item, 'correct': null},
    ]) {
      expect(
        () => decodeAssessmentHistory(
          jsonEncode({
            'version': 1,
            'attempts': [bad],
          }),
        ),
        throwsFormatException,
      );
    }
    expect(
      () => decodeAssessmentHistory(
        encodeAssessmentHistory([original.first, original.first]),
      ),
      throwsFormatException,
    );
    expect(
      () => decodeAssessmentHistory('{"version":2,"attempts":[]}'),
      throwsFormatException,
    );
  });

  group('local assessment store', () {
    late Directory directory;
    late AssessmentHistoryStore store;
    File file() =>
        File('${directory.path}/DrivingCoach/assessment-history.json');
    setUp(() async {
      directory = await Directory.systemTemp.createTemp(
        'drivingcoach_assessment_test_',
      );
      store = AssessmentHistoryStore(localAppData: () => directory.path);
    });
    tearDown(() async => directory.delete(recursive: true));

    test('missing means empty, replace and read across instances without touching manual data', () async {
      expect(await store.read(), isEmpty);
      expect(await file().exists(), isFalse);
      await file().parent.create(recursive: true);
      final manual = File('${file().parent.path}/progress.json');
      await manual.writeAsString('manual data');
      await store.write([attempt('s1', 'single', false)]);
      await store.write([
        attempt('s1', 'single', false),
        attempt('s2', 'multiple', true),
      ]);
      final restored = await AssessmentHistoryStore(
        localAppData: () => directory.path,
      ).read();
      expect(restored, hasLength(2));
      expect(restored.last.correct, isTrue);
      expect(await manual.readAsString(), 'manual data');
    });

    test(
      'malformed or unreadable history is never empty or overwritten on read',
      () async {
        await file().parent.create(recursive: true);
        await file().writeAsString('bad file');
        await expectLater(store.read(), throwsFormatException);
        expect(await file().readAsString(), 'bad file');
        await expectLater(
          AssessmentHistoryStore(localAppData: () => null).read(),
          throwsA(isA<FileSystemException>()),
        );
      },
    );

    test(
      'failed replacement leaves confirmed bytes and cleans temp file',
      () async {
        await store.write([attempt('s1', 'single', false)]);
        final before = await file().readAsString();
        final failing = AssessmentHistoryStore(
          localAppData: () => directory.path,
          replaceFile: (_, _) async =>
              throw const FileSystemException('blocked'),
        );
        await expectLater(
          failing.write([]),
          throwsA(isA<FileSystemException>()),
        );
        expect(await file().readAsString(), before);
        expect(await file().parent.list().length, 1);
      },
    );
  });

  test(
    'controller saves once, locks submitted attempt and deduplicates retry',
    () async {
      var reads = 0;
      var writes = 0;
      final controller = AssessmentController(
        readHistory: () async {
          reads++;
          return [];
        },
        writeHistory: (_) async {
          writes++;
        },
        now: () => date,
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      await controller.initialize();
      final question = bank.byId['single']!;
      final result = await controller.submit(
        sessionId: 's1',
        question: question,
        phase: StudyPhase.simulation,
        response: SelectionAnswer(['a']),
      );
      final duplicate = await controller.submit(
        sessionId: 's1',
        question: question,
        phase: StudyPhase.simulation,
        response: SelectionAnswer(['b']),
      );
      expect(result!.correct, isFalse);
      expect(duplicate, same(result));
      expect(controller.history, hasLength(1));
      expect([reads, writes], [1, 1]);
      expect(
        () => controller.submit(
          sessionId: 's1',
          question: bank.byId['multiple']!,
          phase: StudyPhase.simulation,
          response: SelectionAnswer(['a']),
        ),
        throwsFormatException,
      );
    },
  );

  test(
    'failed read prevents submissions without changing stored data',
    () async {
      final controller = AssessmentController(
        readHistory: () async => throw const FormatException('bad file'),
        writeHistory: (_) async => fail('Unexpected write'),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      expect(controller.unavailable, isTrue);
      expect(controller.history, isNull);
      expect(
        await controller.submit(
          sessionId: 's1',
          question: bank.byId['single']!,
          phase: StudyPhase.recall,
          response: SelectionAnswer(['b']),
        ),
        isNull,
      );
    },
  );

  test('pending save refuses overlapping submissions; failure keeps history and permits retry', () async {
    final entered = Completer<void>();
    final pending = Completer<void>();
    var writes = 0;
    final controller = AssessmentController(
      readHistory: () async => [],
      writeHistory: (_) async {
        if (++writes == 1) {
          entered.complete();
          await pending.future;
        }
      },
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    Future<AssessmentAttempt?> submit() => controller.submit(
      sessionId: 's1',
      question: bank.byId['single']!,
      phase: StudyPhase.recall,
      response: SelectionAnswer(['b']),
    );
    final first = submit();
    await entered.future;
    expect(controller.saving, isTrue);
    expect(controller.history, isEmpty);
    expect(await submit(), isNull);
    pending.completeError(StateError('blocked'));
    expect(await first, isNull);
    expect(controller.saveFailed, isTrue);
    expect(controller.history, isEmpty);
    expect((await submit())!.correct, isTrue);
    expect(controller.history, hasLength(1));
    expect(controller.saveFailed, isFalse);
  });

  testWidgets('normal app exit awaits pending objective history save', (
    tester,
  ) async {
    final pending = Completer<void>();
    final controller = AssessmentController(
      readHistory: () async => [],
      writeHistory: (_) => pending.future,
    );
    await tester.pumpWidget(DrivingCoachApp(assessmentController: controller));
    await tester.pumpAndSettle();
    final save = controller.submit(
      sessionId: 's1',
      question: bank.byId['single']!,
      phase: StudyPhase.recall,
      response: SelectionAnswer(['b']),
    );
    var exited = false;
    final exit = tester.binding.handleRequestAppExit().then((result) {
      exited = true;
      return result;
    });
    await tester.pump();
    expect(exited, isFalse);
    pending.complete();
    await tester.pump();
    expect((await save)!.correct, isTrue);
    expect(await exit, AppExitResponse.exit);
  });
}
