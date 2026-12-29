import 'learning_progress.dart';
import 'question_bank.dart';

enum StudyPhase { recall, reinforcement, simulation }

enum EvidenceState {
  notAssessed,
  needsReinforcement,
  consolidating,
  strongEvidence,
}

typedef AttemptKey = ({String sessionId, String questionId});

class AssessmentAttempt {
  const AssessmentAttempt({
    required this.sessionId,
    required this.questionId,
    required this.concept,
    required this.phase,
    required this.answeredAt,
    required this.correct,
  });

  final String sessionId;
  final String questionId;
  final ConceptKey concept;
  final StudyPhase phase;
  final DateTime answeredAt;
  final bool correct;

  AttemptKey get key => (sessionId: sessionId, questionId: questionId);
  // Reinforcement follows explanation/exposure; it is aided practice, not
  // independent evidence. The phase encodes this without another stored flag.
  bool get aided => phase == StudyPhase.reinforcement;
}

typedef AssessmentHistory = List<AssessmentAttempt>;

class ConceptEvidence {
  const ConceptEvidence({
    required this.state,
    this.lastReviewedAt,
    this.lastUnaidedAt,
    this.lastIncorrectAt,
    required this.unaidedCorrect,
    required this.unaidedIncorrect,
    required this.aidedCorrect,
    required this.aidedIncorrect,
  });

  final EvidenceState state;
  final DateTime? lastReviewedAt;
  final DateTime? lastUnaidedAt;
  final DateTime? lastIncorrectAt;
  final int unaidedCorrect;
  final int unaidedIncorrect;
  final int aidedCorrect;
  final int aidedIncorrect;
}

/// History is append-ordered, even if the system clock changes. Only attempts
/// for currently valid question/concept pairs contribute to current evidence.
ConceptEvidence evidenceFor(
  ConceptKey key,
  QuestionBank bank,
  AssessmentHistory history,
) {
  final correctQuestions = <String>{};
  final correctSessions = <String>{};
  final seen = <AttemptKey>{};
  AssessmentAttempt? latestUnaided;
  DateTime? lastReviewedAt;
  DateTime? lastIncorrectAt;
  var unaidedCorrect = 0;
  var unaidedIncorrect = 0;
  var aidedCorrect = 0;
  var aidedIncorrect = 0;
  for (final attempt in history) {
    if (attempt.concept != key ||
        bank.byId[attempt.questionId]?.concept != key ||
        !seen.add(attempt.key)) {
      continue;
    }
    lastReviewedAt = attempt.answeredAt;
    if (attempt.aided) {
      if (attempt.correct) {
        aidedCorrect++;
      } else {
        aidedIncorrect++;
      }
      continue;
    }
    latestUnaided = attempt;
    if (attempt.correct) {
      unaidedCorrect++;
      correctQuestions.add(attempt.questionId);
      correctSessions.add(attempt.sessionId);
    } else {
      unaidedIncorrect++;
      lastIncorrectAt = attempt.answeredAt;
      correctQuestions.clear();
      correctSessions.clear();
    }
  }
  final state = latestUnaided == null
      ? EvidenceState.notAssessed
      : !latestUnaided.correct
      ? EvidenceState.needsReinforcement
      : correctQuestions.length >= 2 && correctSessions.length >= 2
      ? EvidenceState.strongEvidence
      : EvidenceState.consolidating;
  return ConceptEvidence(
    state: state,
    lastReviewedAt: lastReviewedAt,
    lastUnaidedAt: latestUnaided?.answeredAt,
    lastIncorrectAt: lastIncorrectAt,
    unaidedCorrect: unaidedCorrect,
    unaidedIncorrect: unaidedIncorrect,
    aidedCorrect: aidedCorrect,
    aidedIncorrect: aidedIncorrect,
  );
}

Map<ConceptKey, ConceptEvidence> summarizeEvidence(
  QuestionBank bank,
  AssessmentHistory history,
) => Map.unmodifiable({
  for (final key in bank.coveredConcepts) key: evidenceFor(key, bank, history),
});
