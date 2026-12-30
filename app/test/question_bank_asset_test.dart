import 'package:driving_coach/question_bank.dart';
import 'package:driving_coach/study_resources.dart';
import 'package:driving_coach/study_session.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StudyResources resources;

  setUpAll(() async {
    resources = await loadStudyResources();
  });

  test('bundled questions cover every topic with distinct variants', () {
    final bank = resources.bank;
    expect(resources.topics.length, 38);
    expect(bank.questions.length, greaterThanOrEqualTo(76));
    expect(bank.coveredConcepts.length, greaterThanOrEqualTo(38));
    expect(resources.conceptCount, greaterThan(bank.coveredConcepts.length));
    expect(
      bank.coveredConcepts.map((key) => key.topicId).toSet(),
      resources.topics.keys.toSet(),
    );
    expect(
      bank.questions.map((q) => q.prompt).toSet().length,
      bank.questions.length,
    );
    for (final concept in bank.coveredConcepts) {
      final variants = bank.forConcept(concept);
      expect(variants.length, greaterThanOrEqualTo(2), reason: '$concept');
      expect(variants.any((q) => q.examStyle && q.items.length == 3), isTrue);
      expect(resources.conceptFor(concept).id, concept.conceptId);
    }
  });

  test('completed content batches cover every concept and difficulty', () {
    const completedTopics = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34];
    for (final topicId in completedTopics) {
      for (final section in resources.topics[topicId]!.sections) {
        for (final concept in section.concepts) {
          final variants = resources.bank.forConcept((
            topicId: topicId,
            conceptId: concept.id,
          ));
          expect(
            variants.map((q) => q.difficulty).toSet(),
            QuestionDifficulty.values.toSet(),
            reason: '$topicId/${concept.id}',
          );
          expect(
            variants.any((q) => q.examStyle && q.difficulty != QuestionDifficulty.basic),
            isTrue,
            reason: '$topicId/${concept.id}',
          );
        }
      }
    }
  });

  test('every question has a valid answer and topic source', () {
    final bank = resources.bank;
    expect(
      bank.questions.map((q) => q.format).toSet(),
      QuestionFormat.values.toSet(),
    );
    for (final question in bank.questions) {
      expect(
        gradeAnswer(question, question.answer),
        isTrue,
        reason: question.id,
      );
      final concept = resources.conceptFor(question.concept);
      expect(concept.sourceIds, contains(question.sourceId));
      expect(
        resources.topics[question.concept.topicId]!.sources.any(
          (source) =>
              source.id == question.sourceId &&
              source.url == question.sourceUrl,
        ),
        isTrue,
      );
      if (question.examStyle) {
        expect(question.format, QuestionFormat.singleChoice);
        expect(question.items.length, 3);
      }
    }
  });

  test('visual questions have bundled bytes and descriptions', () async {
    final visual = resources.bank.questions.where((q) => q.image != null);
    expect(visual.length, greaterThanOrEqualTo(2));
    for (final question in visual) {
      expect(question.imageDescription, isNotEmpty);
      expect(
        (await rootBundle.load(question.image!)).lengthInBytes,
        greaterThan(0),
      );
    }
  });

  test('real question bank supports every possible session duration', () {
    for (var minutes = 15; minutes <= 30; minutes++) {
      final plan = prepareStudySession(
        minutes: minutes,
        bank: resources.bank,
        history: [],
        now: DateTime.utc(2026, 12, 29),
      );
      expect(plan.phases.length, minutes < 20 ? 2 : 3);
      expect(plan.phases.fold(0, (sum, p) => sum + p.budget.minutes), minutes);
      expect(plan.phases.every((p) => p.questions.isNotEmpty), isTrue);
      final ids = plan.phases
          .expand((p) => p.questions)
          .map((q) => q.id)
          .toList();
      expect(ids.toSet().length, ids.length);
      if (minutes >= 20) {
        expect(plan.phases.last.questions.every((q) => q.examStyle), isTrue);
      }
    }
  });
}
