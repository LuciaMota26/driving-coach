import 'package:flutter/foundation.dart';

import 'assessment_history.dart';
import 'question_bank.dart';

/// Only confirmed durable attempts are published. Retrying a failed submission
/// uses the same session/question identity; an existing attempt is never replaced.
class AssessmentController extends ChangeNotifier {
  AssessmentController({
    required Future<AssessmentHistory> Function() readHistory,
    required Future<void> Function(AssessmentHistory) writeHistory,
    DateTime Function()? now,
  }) : _readSavedHistory = readHistory,
       _persistHistory = writeHistory,
       _now = now ?? DateTime.now;

  final Future<AssessmentHistory> Function() _readSavedHistory;
  final Future<void> Function(AssessmentHistory) _persistHistory;
  final DateTime Function() _now;
  AssessmentHistory? _history;
  Future<void>? _initialization;
  Future<AssessmentAttempt?>? _pending;
  bool _reading = true;
  bool _saving = false;
  bool _saveFailed = false;
  bool _disposed = false;

  AssessmentHistory? get history => _history;
  bool get reading => _reading;
  bool get unavailable => !_reading && _history == null;
  bool get saving => _saving;
  bool get saveFailed => _saveFailed;
  bool get canSubmit => _history != null && !_saving && !_disposed;

  Future<void> initialize() => _initialization ??= _load();

  Future<void> _load() async {
    try {
      _history = List.unmodifiable(await _readSavedHistory());
    } catch (_) {
      _history = null;
    } finally {
      _reading = false;
      _notify();
    }
  }

  Future<AssessmentAttempt?> submit({
    required String sessionId,
    required StudyQuestion question,
    required StudyPhase phase,
    required QuestionAnswer response,
  }) {
    if (!canSubmit) return Future.value(null);
    if (!validStudyId(sessionId) ||
        (phase == StudyPhase.simulation && !question.examStyle)) {
      throw const FormatException('Invalid session or simulation question.');
    }
    final existing = _history!
        .where((a) => a.sessionId == sessionId && a.questionId == question.id)
        .firstOrNull;
    if (existing != null) {
      if (existing.concept != question.concept || existing.phase != phase) {
        throw const FormatException(
          'Attempt identity conflicts with confirmed history.',
        );
      }
      return Future.value(existing);
    }
    final attempt = AssessmentAttempt(
      sessionId: sessionId,
      questionId: question.id,
      concept: question.concept,
      phase: phase,
      answeredAt: _now().toUtc(),
      correct: gradeAnswer(question, response),
    );
    final candidate = List<AssessmentAttempt>.unmodifiable([
      ..._history!,
      attempt,
    ]);
    _saving = true;
    _saveFailed = false;
    final pending = Future<AssessmentAttempt?>.microtask(
      () => _save(candidate, attempt),
    );
    _pending = pending;
    _notify();
    return pending;
  }

  Future<AssessmentAttempt?> _save(
    AssessmentHistory candidate,
    AssessmentAttempt attempt,
  ) async {
    try {
      await _persistHistory(candidate);
      _history = candidate;
      return attempt;
    } catch (_) {
      _saveFailed = true;
      return null;
    } finally {
      _saving = false;
      _notify();
    }
  }

  Future<void> waitForPendingSave() async {
    await _pending;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
