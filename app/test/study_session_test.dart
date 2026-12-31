import 'dart:convert';
import 'dart:io';

import 'package:driving_coach/assessment_history.dart';
import 'package:driving_coach/question_bank.dart';
import 'package:driving_coach/study_session.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 29, 12);
  final topics = <int, TopicDetail>{};
  final rows = <Map<String, dynamic>>[];
  late QuestionBank bank;

  QuestionBank decode(List<Map<String, dynamic>> questions) =>
      decodeQuestionBank(
        jsonEncode({'version': 1, 'questions': questions}),
        topics: topics,
      );

  setUpAll(() async {
    for (final id in [1, 9, 16, 23, 30, 38]) {
      final topic = await loadTopicDetail(
        () => File('assets/topics/$id.json').readAsString(),
        expectedTopicId: id,
      );
      topics[id] = topic;
      final concept = topic.sections.first.concepts.first;
      final source = topic.sources.firstWhere(
        (s) => concept.sourceIds.contains(s.id),
      );
      // Synthetic variants for planning tests, not study content.
      for (final variant in ['a', 'b', 'mid', 'exam']) {
        rows.add({
          'id': 'test-$id-$variant',
          'topicId': id,
          'conceptId': concept.id,
          'format': 'singleChoice',
          'prompt': 'Fixture $id $variant',
          'difficulty': switch (variant) {
            'mid' => 'intermediate',
            'exam' => 'advanced',
            _ => 'basic',
          },
          'items': [
            {'id': 'a', 'text': 'A'},
            {'id': 'b', 'text': 'B'},
            {'id': 'c', 'text': 'C'},
          ],
          'answer': ['a'],
          'examStyle': variant == 'exam',
          'explanation': 'Fixture',
          'sourceId': source.id,
          'sourceUrl': source.url,
          'reviewDate': '2026-12-29',
        });
      }
    }
    bank = decode(rows);
  });

  SessionPlan plan(
    int minutes, {
    AssessmentHistory history = const [],
    QuestionBank? questionBank,
  }) => prepareStudySession(
    minutes: minutes,
    bank: questionBank ?? bank,
    history: history,
    now: now,
  );

  AssessmentAttempt old(
    String session,
    String questionId,
    bool correct, {
    int daysAgo = 1,
  }) => AssessmentAttempt(
    sessionId: session,
    questionId: questionId,
    concept: bank.byId[questionId]!.concept,
    phase: StudyPhase.recall,
    answeredAt: now.subtract(Duration(days: daysAgo)),
    correct: correct,
  );

  AssessmentAttempt current(StudySession session, bool correct) =>
      AssessmentAttempt(
        sessionId: session.id,
        questionId: session.currentQuestion!.id,
        concept: session.currentQuestion!.concept,
        phase: session.currentPhase.phase,
        answeredAt: now,
        correct: correct,
      );

  test('every duration has exactly the required phases, positive integer budgets and exact total', () {
    for (var minutes = 15; minutes <= 30; minutes++) {
      for (final due in [null, 0, 1, 30]) {
        final budgets = allocateStudyTime(minutes, dueConcepts: due);
        expect(budgets.map((b) => b.phase), [
          StudyPhase.recall,
          StudyPhase.reinforcement,
          if (minutes >= 20) StudyPhase.simulation,
        ]);
        expect(budgets.fold(0, (sum, b) => sum + b.minutes), minutes);
        expect(budgets.every((b) => b.minutes > 0), isTrue);
        expect(budgets[1].minutes, greaterThanOrEqualTo(5));
      }
    }
    expect(allocateStudyTime(15).map((b) => b.minutes), [5, 10]);
    expect(allocateStudyTime(20).map((b) => b.minutes), [3, 10, 7]);
    expect(allocateStudyTime(30).map((b) => b.minutes), [5, 15, 10]);
    expect(allocateStudyTime(15, dueConcepts: 20).first.minutes, 7);
    expect(allocateStudyTime(15, dueConcepts: 0).first.minutes, 4);
    expect(() => allocateStudyTime(14), throwsRangeError);
    expect(() => allocateStudyTime(31), throwsRangeError);
  });

  test(
    'plans are feasible, unique and simulation uses only eligible questions',
    () {
      for (var minutes = 15; minutes <= 30; minutes++) {
        final session = plan(minutes);
        final all = session.phases.expand((p) => p.questions).toList();
        expect(all.map((q) => q.id).toSet().length, all.length);
        expect(session.phases.length, minutes < 20 ? 2 : 3);
        for (final phase in session.phases) {
          expect(phase.questions, isNotEmpty);
          expect(
            phase.questions.fold(
              0,
              (sum, q) => sum + estimatedQuestionSeconds(q, phase.phase),
            ),
            lessThanOrEqualTo(phase.budget.duration.inSeconds),
          );
          if (phase.phase == StudyPhase.simulation) {
            expect(phase.questions.every((q) => q.examStyle), isTrue);
          }
        }
        expect(session.assessableConcepts, 6);
      }
    },
  );

  test('missing required phases fails instead of inventing questions', () {
    final noExam = decode(rows.where((r) => r['examStyle'] == false).toList());
    expect(plan(19, questionBank: noExam).phases, hasLength(2));
    expect(() => plan(20, questionBank: noExam), throwsFormatException);
    expect(
      () => plan(15, questionBank: decode([rows.first])),
      throwsFormatException,
    );
  });

  test('recall prioritizes past errors, then overdue evidence, before new concepts', () {
    final history = [
      old('s1', 'test-16-a', false),
      old('s2', 'test-30-a', true, daysAgo: 4),
    ];
    final recall = plan(15, history: history).phases.first.questions;
    expect(recall.first.concept.topicId, 16);
    expect(recall.first.id, isNot('test-16-a')); // Prefer a distinct variant.
    expect(recall[1].concept.topicId, 30);
    final initial = plan(15).phases.first.questions;
    expect(initial.take(3).map((q) => q.concept.topicId).toSet(), hasLength(3));
  });

  test(
    'recent strong evidence is lower priority than unseen or overdue evidence',
    () {
      final history = [
        old('s1', 'test-1-a', true, daysAgo: 0),
        old('s2', 'test-1-exam', true, daysAgo: 0),
      ];
      final recall = plan(15, history: history).phases.first.questions;
      expect(
        evidenceFor(bank.byId['test-1-a']!.concept, bank, history).state,
        EvidenceState.strongEvidence,
      );
      expect(recall.first.concept.topicId, isNot(1));
    },
  );

  test('overdue order follows due dates rather than last answer dates', () {
    final history = [
      old('s1', 'test-1-a', true, daysAgo: 12),
      old('s2', 'test-1-mid', true, daysAgo: 11),
      old('s3', 'test-1-exam', true, daysAgo: 8),
      old('s4', 'test-9-a', true, daysAgo: 4),
    ];
    final recall = plan(15, history: history).phases.first.questions;
    expect(recall.take(2).map((q) => q.concept.topicId), [9, 1]);
  });

  test(
    'a same-session correction stays urgent; later recovery is not due yet',
    () {
      final history = [
        old('s1', 'test-16-a', false, daysAgo: 0),
        old('s1', 'test-16-b', true, daysAgo: 0),
        old('s2', 'test-30-a', false, daysAgo: 0),
      ];
      expect(
        plan(15, history: history).phases.first.questions.first.concept.topicId,
        16,
      );
      final recovered = [
        ...history,
        old('s3', 'test-16-mid', true, daysAgo: 0),
      ];
      expect(
        plan(
          15,
          history: recovered,
        ).phases.first.questions.first.concept.topicId,
        30,
      );
    },
  );

  test(
    'review backlog reserves new coverage in short and simulated sessions',
    () {
      final slower = decode([
        for (final row in rows)
          if (row['examStyle'] == true)
            row
          else
            {
              ...row,
              'format': 'multipleSelect',
              'answer': ['a', 'b'],
            },
      ]);
      final history = [
        for (final id in [1, 9, 16, 23, 30]) old('s$id', 'test-$id-a', false),
      ];
      for (final minutes in [15, 20]) {
        final result = plan(minutes, history: history, questionBank: slower);
        final recall = result.phases.first;
        expect(recall.questions.first.concept.topicId, isNot(38));
        expect(recall.questions.any((q) => q.concept.topicId == 38), isTrue);
        expect(
          recall.questions.fold<int>(
            0,
            (sum, q) => sum + estimatedQuestionSeconds(q, recall.phase),
          ),
          lessThanOrEqualTo(recall.budget.duration.inSeconds),
        );
        final ids = result.phases
            .expand((p) => p.questions)
            .map((q) => q.id)
            .toList();
        expect(ids.toSet(), hasLength(ids.length));
        expect(result.phases.every((p) => p.questions.isNotEmpty), isTrue);
      }
    },
  );

  test(
    'only one recall slot after simulation reservation prioritizes review',
    () {
      final small = decode(
        rows
            .where(
              (r) => ['test-1-a', 'test-9-a', 'test-16-exam'].contains(r['id']),
            )
            .toList(),
      );
      final result = plan(
        20,
        history: [old('s1', 'test-1-a', false)],
        questionBank: small,
      );
      expect(result.phases.map((p) => p.questions.single.id), [
        'test-1-a',
        'test-9-a',
        'test-16-exam',
      ]);
    },
  );

  test(
    'first diagnostic, recent successes and backlog drive existing budgets',
    () {
      expect(plan(15).phases.first.budget.minutes, 5);
      expect(
        plan(
          15,
          history: [old('s1', 'test-1-a', true, daysAgo: 0)],
        ).phases.first.budget.minutes,
        4,
      );
      final history = [
        for (final id in [1, 9, 16, 23, 30, 38])
          old('s$id', 'test-$id-a', true),
      ];
      expect(plan(15, history: history).phases.first.budget.minutes, 6);
      expect(plan(20, history: history).phases.first.budget.minutes, 5);
      final ids = plan(
        20,
        history: history,
      ).phases.expand((p) => p.questions).map((q) => q.id);
      expect(
        plan(
          20,
          history: history,
        ).phases.expand((p) => p.questions).map((q) => q.id),
        ids,
      );
    },
  );

  test('planner selects target difficulty, prioritizes unresolved advanced errors and falls back', () {
    final key = bank.byId['test-16-a']!.concept;
    StudyQuestion firstFor(
      AssessmentHistory history, {
      QuestionBank? questionBank,
    }) => plan(
      15,
      history: history,
      questionBank: questionBank,
    ).phases.first.questions.firstWhere((q) => q.concept == key);
    expect(firstFor([]).difficulty, QuestionDifficulty.basic);
    final basic = old('s1', 'test-16-a', true, daysAgo: 4);
    expect(firstFor([basic]).difficulty, QuestionDifficulty.intermediate);
    final mid = old('s2', 'test-16-mid', true, daysAgo: 4);
    expect(firstFor([basic, mid]).difficulty, QuestionDifficulty.advanced);
    final wrong = old('s3', 'test-16-exam', false);
    final wrongAgain = old('s4', 'test-16-exam', false);
    expect(
      firstFor([basic, mid, wrong, wrongAgain]).difficulty,
      QuestionDifficulty.intermediate,
    );
    final limited = decode(
      rows.where((r) => r['id'] != 'test-16-mid').toList(),
    );
    expect(
      firstFor([basic], questionBank: limited).difficulty,
      QuestionDifficulty.basic,
    );
  });

  test('simulation mixes available levels and reserves distinct variants', () {
    final mixed = decode([
      for (final row in rows) {...row, 'examStyle': true},
    ]);
    for (var minutes = 20; minutes <= 30; minutes++) {
      final session = plan(minutes, questionBank: mixed);
      final simulation = session.phases.last.questions;
      expect(
        simulation.take(3).map((q) => q.difficulty).toSet(),
        QuestionDifficulty.values.toSet(),
      );
      final ids = session.phases
          .expand((p) => p.questions)
          .map((q) => q.id)
          .toList();
      expect(ids.toSet().length, ids.length);
    }
  });

  test('recall errors replan reinforcement with unused variants and leave simulation reserved', () {
    final session = StudySession(id: 's1', plan: plan(20));
    final missed = session.currentQuestion!.concept;
    final recallId = session.currentQuestion!.id;
    final simulationIds = session.phases.last.questions
        .map((q) => q.id)
        .toSet();
    session.record(current(session, false));
    session.advance();
    while (session.currentPhase.phase == StudyPhase.recall) {
      session.advance();
    }
    expect(session.currentPhase.phase, StudyPhase.reinforcement);
    expect(session.currentQuestion!.concept, missed);
    expect(session.currentQuestion!.id, isNot(recallId));
    expect(
      session.currentPhase.questions.every(
        (q) => !simulationIds.contains(q.id),
      ),
      isTrue,
    );
    expect(
      session.phases.last.questions.map((q) => q.id).toSet(),
      simulationIds,
    );
  });

  test('pause freezes active time, phase and position; phase ends at a question boundary', () {
    var clock = Duration.zero;
    final session = StudySession(
      id: 's1',
      plan: plan(15),
      monotonicNow: () => clock,
    );
    clock = const Duration(minutes: 2);
    session.pause();
    clock = const Duration(minutes: 5);
    expect(session.elapsed, const Duration(minutes: 2));
    expect(session.questionPosition, 1);
    session.advance();
    expect(session.questionPosition, 1);
    session.resume();
    clock = const Duration(minutes: 8);
    expect(session.phaseTargetReached, isTrue);
    expect(session.currentPhase.phase, StudyPhase.recall);
    session.record(current(session, true));
    session.advance();
    expect(session.currentPhase.phase, StudyPhase.reinforcement);
    expect(session.phaseElapsed, Duration.zero);
    clock = const Duration(minutes: 18);
    session.record(current(session, false));
    session.advance();
    expect(session.finished, isTrue);
    expect(session.currentQuestion, isNull);
    expect(session.recap().elapsed, const Duration(minutes: 15));
  });

  test('early finish gives actual scored answers, skips remain unanswered and unstarted phases absent', () {
    final session = StudySession(id: 's1', plan: plan(30));
    final missed = session.currentQuestion!.concept;
    final record = current(session, false);
    session.record(record);
    expect(() => session.record(record), throwsStateError);
    session.advance();
    session.markQuestionPresented();
    session.finish();
    final recap = session.recap();
    expect(recap.results[StudyPhase.recall]!.incorrect, 1);
    expect(recap.results[StudyPhase.recall]!.correct, 0);
    expect(recap.results[StudyPhase.recall]!.unanswered, 1);
    expect(
      recap.results[StudyPhase.recall]!.notPresented,
      greaterThanOrEqualTo(0),
    );
    expect(recap.results.containsKey(StudyPhase.reinforcement), isFalse);
    expect(recap.results.containsKey(StudyPhase.simulation), isFalse);
    expect(recap.weakConcepts, {missed});
  });

  test('simulation recap distinguishes correct, incorrect and unanswered; aided phase remains distinct', () {
    final session = StudySession(id: 's1', plan: plan(30));
    while (session.currentPhase.phase != StudyPhase.simulation) {
      session.advance();
    }
    final total = session.currentPhase.questions.length;
    expect(total, greaterThanOrEqualTo(2));
    session.record(current(session, true));
    session.advance();
    session.record(current(session, false));
    session.finish();
    final recap = session.recap();
    expect(recap.completedPhases, [
      StudyPhase.recall,
      StudyPhase.reinforcement,
    ]);
    expect(recap.results[StudyPhase.simulation]!.correct, 1);
    expect(recap.results[StudyPhase.simulation]!.incorrect, 1);
    expect(recap.results[StudyPhase.simulation]!.unanswered, 0);
    expect(recap.results[StudyPhase.simulation]!.notPresented, total - 2);
    expect(recap.results[StudyPhase.reinforcement]!.answered, 0);
  });

  test('phase time cutoff does not count unseen questions as skipped', () {
    var clock = Duration.zero;
    final session = StudySession(
      id: 's1',
      plan: plan(20),
      monotonicNow: () => clock,
    );
    final total = session.currentPhase.questions.length;
    final shown = session.currentQuestion!.id;
    session.record(current(session, true));
    clock = session.currentPhase.budget.duration;
    session.advance();
    expect(session.wasPresented(shown), isTrue);
    expect(session.wasSkipped(shown), isFalse);
    session.finish();
    final result = session.recap().results[StudyPhase.recall]!;
    expect(result.correct, 1);
    expect(result.unanswered, 0);
    expect(result.notPresented, total - 1);
  });
}
