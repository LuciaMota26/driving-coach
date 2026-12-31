import 'assessment_history.dart';
import 'learning_progress.dart';
import 'question_bank.dart';

enum ReviewStatus { unassessed, urgent, due, notDue }

const _intervals = [1, 3, 7, 14, 30];

/// Derived scheduling state, separate from objective mastery and manual progress.
class ReviewSchedule {
  const ReviewSchedule({
    required this.status,
    required this.intervalDays,
    this.dueAt,
    this.lastErrorAt,
  });

  final ReviewStatus status;
  final int intervalDays;
  final DateTime? dueAt;
  final DateTime? lastErrorAt;
}

class _ReviewReplay {
  int index = 0;
  DateTime? dueAt;
  DateTime? lastErrorAt;
  DateTime? _lastEffectiveAt;
  String? _creditedSession;
  String? _creditedQuestion;
  String? _errorSession;
  QuestionDifficulty? _pendingError;

  void apply(
    AssessmentAttempt attempt,
    QuestionDifficulty difficulty,
    DateTime now,
  ) {
    var at = attempt.answeredAt.toUtc();
    if (at.isAfter(now)) at = now;
    final previous = _lastEffectiveAt;
    if (previous != null && at.isBefore(previous)) at = previous;
    _lastEffectiveAt = at;

    if (!attempt.correct) {
      index = 0;
      dueAt = null;
      lastErrorAt = at;
      _errorSession = attempt.sessionId;
      final pending = _pendingError;
      if (pending == null || difficulty.index > pending.index) {
        _pendingError = difficulty;
      }
      return;
    }

    final pending = _pendingError;
    if (pending != null) {
      if (attempt.sessionId == _errorSession ||
          difficulty.index < pending.index) {
        return;
      }
      _pendingError = null;
      _errorSession = null;
      index = 0;
    } else if (dueAt != null) {
      if (attempt.sessionId == _creditedSession || at.isBefore(dueAt!)) {
        return;
      }
      if (attempt.questionId != _creditedQuestion &&
          index < _intervals.length - 1) {
        index++;
      }
    }

    _creditedSession = attempt.sessionId;
    _creditedQuestion = attempt.questionId;
    dueAt = at.add(Duration(days: _intervals[index]));
  }

  ReviewSchedule snapshot(DateTime now) {
    final due = dueAt;
    final status = _pendingError != null
        ? ReviewStatus.urgent
        : due == null
        ? ReviewStatus.unassessed
        : now.isBefore(due)
        ? ReviewStatus.notDue
        : ReviewStatus.due;
    return ReviewSchedule(
      status: status,
      intervalDays: status == ReviewStatus.unassessed ? 0 : _intervals[index],
      dueAt: due,
      lastErrorAt: lastErrorAt,
    );
  }
}

/// Replay valid unaided attempts in append order, independently for each
/// concept. Pending errors follow at least the existing evidence rule: a lower
/// difficulty cannot clear a higher outstanding error. Unlike mastery evidence,
/// scheduling also requires recovery in a later session.
Map<ConceptKey, ReviewSchedule> deriveReviewSchedules(
  QuestionBank bank,
  AssessmentHistory history,
  DateTime now,
) {
  final utcNow = now.toUtc();
  final states = {for (final key in bank.coveredConcepts) key: _ReviewReplay()};
  final seen = <AttemptKey>{};
  for (final attempt in history) {
    final question = bank.byId[attempt.questionId];
    if (question == null ||
        question.concept != attempt.concept ||
        !validStudyId(attempt.sessionId) ||
        !seen.add(attempt.key) ||
        attempt.aided) {
      continue;
    }
    states[attempt.concept]!.apply(attempt, question.difficulty, utcNow);
  }
  return Map.unmodifiable({
    for (final entry in states.entries) entry.key: entry.value.snapshot(utcNow),
  });
}
