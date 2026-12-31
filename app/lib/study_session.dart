import 'dart:math' as math;

import 'assessment_history.dart';
import 'learning_progress.dart';
import 'question_bank.dart';
import 'review_schedule.dart';

class PhaseBudget {
  const PhaseBudget(this.phase, this.minutes);
  final StudyPhase phase;
  final int minutes;
  Duration get duration => Duration(minutes: minutes);
}

List<PhaseBudget> allocateStudyTime(int minutes, {int? dueConcepts}) {
  if (minutes < 15 || minutes > 30) throw RangeError.range(minutes, 15, 30);
  final simulated = minutes >= 20;
  final simulation = simulated ? (minutes / 3).round() : 0;
  final baseline = (minutes / (simulated ? 6 : 3)).round();
  var recall = baseline;
  // Null indicates a first diagnostic, not zero weaknesses.
  if (dueConcepts != null) {
    if (dueConcepts > baseline) {
      recall += math.min(2, dueConcepts - baseline);
    } else if (dueConcepts == 0) {
      recall--;
    }
  }
  recall = recall.clamp(2, minutes - simulation - 5);
  return List.unmodifiable([
    PhaseBudget(StudyPhase.recall, recall),
    PhaseBudget(StudyPhase.reinforcement, minutes - recall - simulation),
    if (simulated) PhaseBudget(StudyPhase.simulation, simulation),
  ]);
}

int _reviewPriority(ReviewStatus status) => switch (status) {
  ReviewStatus.urgent => 0,
  ReviewStatus.due => 1,
  ReviewStatus.unassessed => 2,
  ReviewStatus.notDue => 3,
};

bool _needsReview(ReviewSchedule schedule) =>
    schedule.status == ReviewStatus.urgent ||
    schedule.status == ReviewStatus.due;

/// Interleave contiguous topic bands for a broad initial diagnostic, without
/// inventing weaknesses or depending on catalog row positions.
Map<int, int> _spreadTopicOrder(Set<ConceptKey> keys) {
  final topics = keys.map((k) => k.topicId).toSet().toList()..sort();
  final groups = List.generate(
    5,
    (i) => topics.sublist(i * topics.length ~/ 5, (i + 1) * topics.length ~/ 5),
  );
  final order = [
    for (var index = 0; index < topics.length; index++)
      for (final group in groups)
        if (index < group.length) group[index],
  ];
  return {for (var i = 0; i < order.length; i++) order[i]: i};
}

List<StudyQuestion> _rankedQuestions(
  QuestionBank bank,
  AssessmentHistory history,
  DateTime now, {
  Map<ConceptKey, ReviewSchedule>? schedules,
  Set<ConceptKey> preferred = const {},
}) {
  final evidence = summarizeEvidence(bank, history);
  final reviews = schedules ?? deriveReviewSchedules(bank, history, now);
  final spread = _spreadTopicOrder(bank.coveredConcepts);
  final keys = evidence.keys.toList()
    ..sort((a, b) {
      if (preferred.contains(a) != preferred.contains(b)) {
        return preferred.contains(a) ? -1 : 1;
      }
      final ra = reviews[a]!;
      final rb = reviews[b]!;
      final priority = _reviewPriority(ra.status).compareTo(
        _reviewPriority(rb.status),
      );
      if (priority != 0) return priority;
      final dateA = ra.status == ReviewStatus.urgent
          ? ra.lastErrorAt
          : ra.dueAt;
      final dateB = rb.status == ReviewStatus.urgent
          ? rb.lastErrorAt
          : rb.dueAt;
      if (_needsReview(ra) && dateA != null && dateB != null) {
        final dateOrder = dateA.compareTo(dateB);
        if (dateOrder != 0) return dateOrder;
      }
      final topic = ra.status == ReviewStatus.unassessed
          ? spread[a.topicId]!.compareTo(spread[b.topicId]!)
          : a.topicId.compareTo(b.topicId);
      return topic != 0 ? topic : a.conceptId.compareTo(b.conceptId);
    });
  final lastQuestionUse = <String, DateTime>{};
  for (final attempt in history) {
    if (bank.byId[attempt.questionId]?.concept == attempt.concept) {
      lastQuestionUse[attempt.questionId] = attempt.answeredAt;
    }
  }
  final queues = [
    for (final key in keys)
      bank.forConcept(key).toList()..sort((a, b) {
        final target = evidence[key]!.targetDifficulty.index;
        final distance = (a.difficulty.index - target).abs().compareTo(
          (b.difficulty.index - target).abs(),
        );
        if (distance != 0) return distance;
        // When equally near, prefer the easier practice question.
        final level = a.difficulty.index.compareTo(b.difficulty.index);
        if (level != 0) return level;
        final lastA = lastQuestionUse[a.id];
        final lastB = lastQuestionUse[b.id];
        if ((lastA == null) != (lastB == null)) return lastA == null ? -1 : 1;
        if (lastA != null && lastB != null) {
          final date = lastA.compareTo(lastB);
          if (date != 0) return date;
        }
        if (a.examStyle != b.examStyle) return a.examStyle ? 1 : -1;
        return a.id.compareTo(b.id);
      }),
  ];
  // Prefer one variant per concept before revisiting another variant.
  final longest = queues.fold<int>(0, (max, q) => math.max(max, q.length));
  return [
    for (var index = 0; index < longest; index++)
      for (final queue in queues)
        if (index < queue.length) queue[index],
  ];
}

/// Approximate effort, including time to read feedback (and the learning block
/// during reinforcement), not a per-question deadline.
int estimatedQuestionSeconds(StudyQuestion question, StudyPhase phase) {
  final answer = switch (question.format) {
    QuestionFormat.singleChoice => 45,
    QuestionFormat.multipleSelect => 60,
    QuestionFormat.matching || QuestionFormat.ordering => 75,
  };
  return phase == StudyPhase.reinforcement ? answer + 60 : answer;
}

List<StudyQuestion> _pick(
  Iterable<StudyQuestion> candidates,
  PhaseBudget budget,
  int limit,
) {
  var remaining = budget.duration.inSeconds;
  final selected = <StudyQuestion>[];
  for (final q in candidates) {
    if (selected.length >= limit) break;
    final cost = estimatedQuestionSeconds(q, budget.phase);
    if (cost > remaining) continue;
    selected.add(q);
    remaining -= cost;
  }
  return selected;
}

/// Rebuild the round-robin in the original concept order after reserving
/// simulation questions; a missing first variant must not hide a concept.
List<StudyQuestion> _recallPool(
  List<StudyQuestion> ranked,
  Set<String> reserved,
) {
  final queues = <ConceptKey, List<StudyQuestion>>{};
  for (final question in ranked) {
    final queue = queues.putIfAbsent(question.concept, () => []);
    if (!reserved.contains(question.id)) queue.add(question);
  }
  final longest = queues.values.fold<int>(
    0,
    (max, q) => math.max(max, q.length),
  );
  return [
    for (var i = 0; i < longest; i++)
      for (final queue in queues.values)
        if (i < queue.length) queue[i],
  ];
}

/// Keep greedy priorities unless they would starve one category. In that case
/// reserve a feasible review/new pair, then fill the remaining budget without
/// sacrificing the other required phases.
List<StudyQuestion> _pickRecall(
  List<StudyQuestion> candidates,
  PhaseBudget budget,
  int limit,
  Map<ConceptKey, ReviewSchedule> schedules,
) {
  final normal = _pick(candidates, budget, limit);
  bool review(StudyQuestion q) => _needsReview(schedules[q.concept]!);
  bool unseen(StudyQuestion q) =>
      schedules[q.concept]!.status == ReviewStatus.unassessed;
  if (limit < 2 || (normal.any(review) && normal.any(unseen))) return normal;

  int cost(StudyQuestion q) => estimatedQuestionSeconds(q, budget.phase);
  final total = budget.duration.inSeconds;
  final newQuestions = candidates.where(unseen).toList();
  if (newQuestions.isEmpty) return normal;
  final minNewCost = newQuestions.map(cost).reduce(math.min);
  final firstReview = candidates
      .where(review)
      .where((q) => cost(q) + minNewCost <= total)
      .firstOrNull;
  if (firstReview == null) return normal;
  final firstNew = newQuestions.firstWhere(
    (q) => cost(q) + cost(firstReview) <= total,
  );
  final selected = [firstReview, firstNew];
  final ids = {firstReview.id, firstNew.id};
  final concepts = {firstReview.concept, firstNew.concept};
  var remaining = total - cost(firstReview) - cost(firstNew);
  // Cover distinct concepts first, then additional variants if space remains.
  for (final distinctOnly in [true, false]) {
    for (final q in candidates) {
      if (selected.length >= limit) return selected;
      if (ids.contains(q.id) ||
          (distinctOnly && concepts.contains(q.concept))) {
        continue;
      }
      final seconds = cost(q);
      if (seconds > remaining) continue;
      selected.add(q);
      ids.add(q.id);
      concepts.add(q.concept);
      remaining -= seconds;
    }
  }
  return selected;
}

/// Interleave the eligible levels, preserving ranking within each level.
/// Intermediate and advanced go first when only a few questions fit.
List<StudyQuestion> _mixSimulation(List<StudyQuestion> candidates) {
  final queues = [
    for (final difficulty in [
      QuestionDifficulty.intermediate,
      QuestionDifficulty.advanced,
      QuestionDifficulty.basic,
    ])
      candidates.where((q) => q.difficulty == difficulty).toList(),
  ];
  return [
    for (var i = 0; i < candidates.length; i++)
      for (final queue in queues)
        if (i < queue.length) queue[i],
  ];
}

class PlannedPhase {
  PlannedPhase(this.budget, Iterable<StudyQuestion> questions)
    : questions = List.unmodifiable(questions);
  final PhaseBudget budget;
  final List<StudyQuestion> questions;
  StudyPhase get phase => budget.phase;
}

class SessionPlan {
  SessionPlan._(
    this.minutes,
    List<PlannedPhase> phases,
    this.bank,
    AssessmentHistory history,
    this.preparedAt,
  ) : phases = List.unmodifiable(phases),
      history = List.unmodifiable(history);
  final int minutes;
  final List<PlannedPhase> phases;
  final QuestionBank bank;
  final AssessmentHistory history;
  final DateTime preparedAt;
  Duration get target => Duration(minutes: minutes);
  int get assessableConcepts => bank.coveredConcepts.length;
}

/// Reserve simulation variants before finalizing recall, and keep a nonempty
/// reinforcement pool. A required phase is never silently omitted.
SessionPlan prepareStudySession({
  required int minutes,
  required QuestionBank bank,
  required AssessmentHistory history,
  required DateTime now,
}) {
  final schedules = deriveReviewSchedules(bank, history, now);
  final hasUnaided = schedules.values.any(
    (s) => s.status != ReviewStatus.unassessed,
  );
  final due = hasUnaided ? schedules.values.where(_needsReview).length : null;
  final budgets = allocateStudyTime(minutes, dueConcepts: due);
  final ranked = _rankedQuestions(bank, history, now, schedules: schedules);
  if (ranked.length < budgets.length) {
    throw const FormatException('Insufficient questions for requested phases.');
  }
  final recallPreview = _pickRecall(
    ranked,
    budgets[0],
    ranked.length - 1,
    schedules,
  );
  final recallConcepts = recallPreview.map((q) => q.concept).toSet();
  final examCandidates = ranked.where((q) => q.examStyle).toList();
  // Leave alternative variants for recall errors to be reinforced. Prefer
  // other concepts for simulation, but never invent questions if pool is small.
  final simulationOrder = [
    ...examCandidates.where((q) => !recallConcepts.contains(q.concept)),
    ...examCandidates.where((q) => recallConcepts.contains(q.concept)),
  ];
  final simulation = budgets.length == 3
      ? _pick(_mixSimulation(simulationOrder), budgets[2], ranked.length - 2)
      : <StudyQuestion>[];
  if (budgets.length == 3 && simulation.isEmpty) {
    throw const FormatException('No valid simulation questions.');
  }
  final reserved = simulation.map((q) => q.id).toSet();
  final recallPool = _recallPool(ranked, reserved);
  final recall = _pickRecall(
    recallPool,
    budgets[0],
    recallPool.length - 1,
    schedules,
  );
  reserved.addAll(recall.map((q) => q.id));
  final reinforcement = _pick(
    ranked.where((q) => !reserved.contains(q.id)),
    budgets[1],
    ranked.length,
  );
  if (recall.isEmpty || reinforcement.isEmpty) {
    throw const FormatException('Insufficient practice questions.');
  }
  return SessionPlan._(
    minutes,
    [
      PlannedPhase(budgets[0], recall),
      PlannedPhase(budgets[1], reinforcement),
      if (simulation.isNotEmpty) PlannedPhase(budgets[2], simulation),
    ],
    bank,
    history,
    now,
  );
}

class PhaseResult {
  const PhaseResult({
    required this.correct,
    required this.incorrect,
    required this.unanswered,
    required this.notPresented,
  });
  final int correct;
  final int incorrect;
  final int unanswered;
  final int notPresented;
  int get answered => correct + incorrect;
  int get presented => answered + unanswered;
}

class SessionRecap {
  SessionRecap({
    required this.elapsed,
    required Iterable<StudyPhase> completedPhases,
    required Map<StudyPhase, PhaseResult> results,
    required Iterable<ConceptKey> weakConcepts,
  }) : completedPhases = List.unmodifiable(completedPhases),
       results = Map.unmodifiable(results),
       weakConcepts = Set.unmodifiable(weakConcepts);
  final Duration elapsed;
  final List<StudyPhase> completedPhases;
  final Map<StudyPhase, PhaseResult> results;
  final Set<ConceptKey> weakConcepts;
}

/// In-memory run state. The answer is recorded only after the history controller
/// confirms it was saved. UI may show feedback before calling advance().
class StudySession {
  StudySession({
    required this.id,
    required this.plan,
    Duration Function()? monotonicNow,
  }) : _now = monotonicNow ?? _stopwatchClock(),
       _phases = List.of(plan.phases) {
    if (!validStudyId(id)) throw const FormatException('Invalid session ID.');
    _started = _now();
  }

  static Duration Function() _stopwatchClock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  final String id;
  final SessionPlan plan;
  final Duration Function() _now;
  final List<PlannedPhase> _phases;
  final _answers = <String, AssessmentAttempt>{};
  final _exposed = <String>{};
  final _skipped = <String>{};
  final _completed = <StudyPhase>[];
  late final Duration _started;
  Duration _pauseTotal = Duration.zero;
  Duration? _pauseStarted;
  Duration? _finishedElapsed;
  Duration _phaseStarted = Duration.zero;
  int _phaseIndex = 0;
  int _questionIndex = 0;

  bool get paused => _pauseStarted != null && !finished;
  bool get finished => _finishedElapsed != null;
  Duration get elapsed =>
      _finishedElapsed ?? (_pauseStarted ?? _now()) - _started - _pauseTotal;
  Duration get phaseElapsed => elapsed - _phaseStarted;
  List<PlannedPhase> get phases => List.unmodifiable(_phases);
  PlannedPhase get currentPhase => _phases[_phaseIndex];
  StudyQuestion? get currentQuestion =>
      finished ? null : currentPhase.questions[_questionIndex];
  int get questionPosition => _questionIndex + 1;
  int get phasePosition => _phaseIndex + 1;
  AssessmentAttempt? get currentOutcome => _answers[currentQuestion?.id];
  bool get phaseTargetReached => phaseElapsed >= currentPhase.budget.duration;

  bool wasPresented(String questionId) => _exposed.contains(questionId);
  bool wasSkipped(String questionId) => _skipped.contains(questionId);

  /// A prepared question is not necessarily shown: a time boundary or a
  /// transition may leave it outside the actual study session.
  void markQuestionPresented() {
    if (!finished && !paused) _exposed.add(currentQuestion!.id);
  }

  void pause() {
    if (!finished && !paused) _pauseStarted = _now();
  }

  void resume() {
    if (!paused) return;
    _pauseTotal += _now() - _pauseStarted!;
    _pauseStarted = null;
  }

  void record(AssessmentAttempt attempt) {
    final q = currentQuestion;
    if (paused ||
        q == null ||
        currentOutcome != null ||
        attempt.sessionId != id ||
        attempt.questionId != q.id ||
        attempt.concept != q.concept ||
        attempt.phase != currentPhase.phase) {
      throw StateError(
        'Attempt does not match the current unanswered question.',
      );
    }
    _answers[q.id] = attempt;
    markQuestionPresented();
  }

  /// Call after feedback or an explicit skip; skipped questions are not evidence.
  void advance() {
    if (finished || paused) return;
    markQuestionPresented();
    if (currentOutcome == null) _skipped.add(currentQuestion!.id);
    final targetReached = elapsed >= plan.target;
    final phaseEnd =
        phaseTargetReached ||
        _questionIndex + 1 >= currentPhase.questions.length;
    if (phaseEnd) _completed.add(currentPhase.phase);
    if (targetReached || (phaseEnd && _phaseIndex + 1 >= _phases.length)) {
      finish();
      return;
    }
    if (!phaseEnd) {
      _questionIndex++;
      return;
    }
    _phaseIndex++;
    _questionIndex = 0;
    _phaseStarted = elapsed;
    if (currentPhase.phase == StudyPhase.reinforcement) _prepareReinforcement();
  }

  void _prepareReinforcement() {
    final mistakes = _answers.values
        .where((a) => a.phase == StudyPhase.recall && !a.correct)
        .map((a) => a.concept)
        .toSet();
    final reserved = {
      ..._exposed,
      ..._answers.keys,
      for (final phase in _phases.where(
        (p) => p.phase == StudyPhase.simulation,
      ))
        for (final q in phase.questions) q.id,
    };
    final ranked = _rankedQuestions(
      plan.bank,
      [...plan.history, ..._answers.values],
      plan.preparedAt,
      preferred: mistakes,
    );
    final questions = _pick(
      ranked.where((q) => !reserved.contains(q.id)),
      currentPhase.budget,
      ranked.length,
    );
    // The preflight plan guaranteed a nonempty reserved reinforcement pool.
    if (questions.isEmpty) {
      throw StateError('No remaining reinforcement questions.');
    }
    _phases[_phaseIndex] = PlannedPhase(currentPhase.budget, questions);
  }

  void finish() {
    if (finished) return;
    _finishedElapsed = elapsed;
    _pauseStarted = null;
  }

  SessionRecap recap() {
    if (!finished) {
      throw StateError('Finish the session before requesting its recap.');
    }
    // Do not count unstarted phases as unanswered; they were not reached.
    final started = _phases.take(_phaseIndex + 1);
    final results = <StudyPhase, PhaseResult>{};
    for (final phase in started) {
      final answers = _answers.values.where((a) => a.phase == phase.phase);
      final correct = answers.where((a) => a.correct).length;
      final incorrect = answers.length - correct;
      final presented = phase.questions.where((q) => wasPresented(q.id)).length;
      results[phase.phase] = PhaseResult(
        correct: correct,
        incorrect: incorrect,
        unanswered: presented - correct - incorrect,
        notPresented: phase.questions.length - presented,
      );
    }
    return SessionRecap(
      elapsed: elapsed,
      completedPhases: _completed,
      results: results,
      weakConcepts: _answers.values
          .where((a) => !a.correct)
          .map((a) => a.concept),
    );
  }
}
