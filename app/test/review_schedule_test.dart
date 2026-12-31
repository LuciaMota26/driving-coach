import 'dart:convert';
import 'dart:io';

import 'package:driving_coach/assessment_history.dart';
import 'package:driving_coach/assessment_history_store.dart';
import 'package:driving_coach/learning_progress.dart';
import 'package:driving_coach/question_bank.dart';
import 'package:driving_coach/review_schedule.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 12, 1, 12);
  DateTime day(int offset) => start.add(Duration(days: offset));
  late TopicDetail topic;
  late ConceptKey key;
  late ConceptKey other;
  late List<Map<String, dynamic>> rows;
  late QuestionBank bank;

  QuestionBank decode(List<Map<String, dynamic>> entries) => decodeQuestionBank(
    jsonEncode({'version': 1, 'questions': entries}),
    topics: {topic.topicId: topic},
  );

  setUpAll(() async {
    topic = await loadTopicDetail(
      () => File('assets/topics/1.json').readAsString(),
      expectedTopicId: 1,
    );
    final concepts = topic.sections.expand((s) => s.concepts).take(2).toList();
    key = (topicId: topic.topicId, conceptId: concepts[0].id);
    other = (topicId: topic.topicId, conceptId: concepts[1].id);
    Map<String, dynamic> row(
      String id,
      TopicConcept concept,
      String difficulty,
    ) {
      final source = topic.sources.firstWhere(
        (s) => concept.sourceIds.contains(s.id),
      );
      return {
        'id': id,
        'topicId': topic.topicId,
        'conceptId': concept.id,
        'format': 'singleChoice',
        'difficulty': difficulty,
        'prompt': 'Fixture $id',
        'items': [
          {'id': 'a', 'text': 'A'},
          {'id': 'b', 'text': 'B'},
          {'id': 'c', 'text': 'C'},
        ],
        'answer': ['a'],
        'examStyle': true,
        'explanation': 'Fixture',
        'sourceId': source.id,
        'sourceUrl': source.url,
        'reviewDate': '2026-12-29',
      };
    }

    rows = [
      row('basic-a', concepts[0], 'basic'),
      row('basic-b', concepts[0], 'basic'),
      row('advanced-a', concepts[0], 'advanced'),
      row('advanced-b', concepts[0], 'advanced'),
      row('other-a', concepts[1], 'basic'),
    ];
    bank = decode(rows);
  });

  AssessmentAttempt attempt(
    String session,
    String question,
    int offset, {
    bool correct = true,
    StudyPhase phase = StudyPhase.recall,
    ConceptKey? concept,
    DateTime? at,
  }) => AssessmentAttempt(
    sessionId: session,
    questionId: question,
    concept: concept ?? bank.byId[question]!.concept,
    phase: phase,
    answeredAt: at ?? day(offset),
    correct: correct,
  );

  ReviewSchedule review(
    AssessmentHistory history,
    int offset, {
    QuestionBank? questionBank,
    DateTime? now,
  }) => deriveReviewSchedules(
    questionBank ?? bank,
    history,
    now ?? day(offset),
  )[key]!;

  test('unassessed and aided practice have no due date', () {
    final result = review([
      attempt('s1', 'basic-a', 0, phase: StudyPhase.reinforcement),
      attempt(
        's2',
        'basic-b',
        1,
        correct: false,
        phase: StudyPhase.reinforcement,
      ),
    ], 2);
    expect(result.status, ReviewStatus.unassessed);
    expect(result.intervalDays, 0);
    expect(result.dueAt, isNull);
  });

  test('first correct becomes due at an exact elapsed UTC day', () {
    final history = [attempt('s1', 'basic-a', 0)];
    final early = review(
      history,
      0,
      now: day(1).subtract(const Duration(microseconds: 1)),
    );
    expect(early.status, ReviewStatus.notDue);
    expect(early.dueAt, day(1));
    expect(review(history, 1).status, ReviewStatus.due);
    expect(review(history, 9).dueAt, day(1));
  });

  test('distinct due successes grow intervals and cap at thirty days', () {
    final history = <AssessmentAttempt>[];
    final offsets = [0, 1, 4, 11, 25, 55, 85];
    final intervals = [1, 3, 7, 14, 30, 30, 30];
    for (var i = 0; i < offsets.length; i++) {
      history.add(attempt('s$i', i.isEven ? 'basic-a' : 'basic-b', offsets[i]));
      final result = review(history, offsets[i]);
      expect(result.intervalDays, intervals[i]);
      expect(result.dueAt, day(offsets[i] + intervals[i]));
      expect(result.status, ReviewStatus.notDue);
    }
  });

  test('early correct and another correct in same credited session do not postpone', () {
    final history = [
      attempt('s1', 'basic-a', 0),
      attempt('s1', 'basic-b', 2),
      attempt('s2', 'advanced-a', 2),
      attempt('s3', 'advanced-b', 3),
    ];
    final result = review(history, 3);
    expect(result.intervalDays, 3);
    expect(result.dueAt, day(5));
  });

  test('same variant on a due later session maintains interval', () {
    final result = review([
      attempt('s1', 'basic-a', 0),
      attempt('s2', 'basic-a', 1),
    ], 1);
    expect(result.intervalDays, 1);
    expect(result.dueAt, day(2));
  });

  test('advanced error remains urgent despite same-session, easier or aided successes', () {
    final history = [
      attempt('s1', 'basic-a', 0),
      attempt('s2', 'basic-b', 1),
      attempt('s3', 'advanced-a', 4, correct: false),
      attempt('s3', 'advanced-b', 4),
      attempt('s4', 'basic-a', 5),
      attempt('s5', 'advanced-b', 6, phase: StudyPhase.reinforcement),
      attempt('s6', 'basic-b', 7, correct: false),
    ];
    final urgent = review(history, 7);
    expect(urgent.status, ReviewStatus.urgent);
    expect(urgent.dueAt, isNull);
    expect(urgent.intervalDays, 1);
    expect(urgent.lastErrorAt, day(7));
    history.add(attempt('s7', 'advanced-a', 8, phase: StudyPhase.simulation));
    final recovered = review(history, 8);
    expect(recovered.status, ReviewStatus.notDue);
    expect(recovered.intervalDays, 1);
    expect(recovered.dueAt, day(9));
  });

  test(
    'an incorrect early unaided answer resets a future review immediately',
    () {
      final result = review([
        attempt('s1', 'basic-a', 0),
        attempt('s2', 'basic-b', 1),
        attempt('s3', 'advanced-a', 2, correct: false),
      ], 2);
      expect(result.status, ReviewStatus.urgent);
      expect(result.intervalDays, 1);
    },
  );

  test('non-UTC, future and backwards dates are handled in append order', () {
    final history = [
      attempt('s1', 'basic-a', 0, at: day(0).toLocal()),
      attempt('s2', 'advanced-a', 99, correct: false),
      attempt('s3', 'advanced-b', -10),
    ];
    final result = review(history, 5);
    expect(result.lastErrorAt, day(5));
    expect(result.dueAt, day(6));
    expect(result.dueAt!.isUtc, isTrue);
    expect(history[1].answeredAt, day(99));
    expect(history[2].answeredAt, day(-10));
  });

  test('duplicates and invalid pairs or session IDs cannot alter schedule', () {
    final history = [
      attempt('s1', 'basic-a', 0),
      attempt('s1', 'basic-a', 1, correct: false),
      attempt('s2', 'missing', 2, correct: false, concept: key),
      attempt('s3', 'other-a', 2, correct: false, concept: key),
      attempt('INVALID', 'basic-b', 2, correct: false),
    ];
    final result = review(history, 2);
    expect(result.status, ReviewStatus.due);
    expect(result.dueAt, day(1));
    expect(
      deriveReviewSchedules(bank, history, day(2))[other]!.status,
      ReviewStatus.unassessed,
    );
  });

  test('missing question is ignored until bank returns; persistence replay is stable', () {
    final history = [
      attempt('s1', 'basic-a', 0),
      attempt('s2', 'advanced-a', 1, correct: false),
      attempt('s3', 'other-a', 2),
    ];
    final reduced = decode(rows.where((r) => r['id'] != 'advanced-a').toList());
    expect(review(history, 3, questionBank: reduced).status, ReviewStatus.due);
    final restored = decodeAssessmentHistory(encodeAssessmentHistory(history));
    expect(review(restored, 3).status, ReviewStatus.urgent);
    expect(deriveReviewSchedules(bank, restored, day(3))[other]!.dueAt, day(3));
    expect(history.length, 3);
  });
}
