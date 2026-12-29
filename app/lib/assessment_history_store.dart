import 'dart:convert';
import 'dart:io';

import 'assessment_history.dart';
import 'learning_progress.dart';
import 'question_bank.dart';

typedef AssessmentFileReplacer = Future<void> Function(File temp, File target);

String encodeAssessmentHistory(AssessmentHistory history) => jsonEncode({
  'version': 1,
  'attempts': [
    for (final attempt in history)
      {
        'sessionId': attempt.sessionId,
        'questionId': attempt.questionId,
        'topicId': attempt.concept.topicId,
        'conceptId': attempt.concept.conceptId,
        'phase': attempt.phase.name,
        'answeredAt': attempt.answeredAt.toUtc().toIso8601String(),
        'correct': attempt.correct,
      },
  ],
});

AssessmentHistory decodeAssessmentHistory(String text) {
  final root = jsonDecode(text);
  if (root is! Map<String, dynamic> ||
      root['version'] is! int ||
      root['version'] != 1 ||
      root['attempts'] is! List) {
    throw const FormatException('Invalid assessment history.');
  }
  final history = <AssessmentAttempt>[];
  final seen = <AttemptKey>{};
  for (final row in root['attempts'] as List) {
    if (row is! Map<String, dynamic> ||
        row['sessionId'] is! String ||
        row['questionId'] is! String ||
        row['topicId'] is! int ||
        row['conceptId'] is! String ||
        row['answeredAt'] is! String ||
        row['correct'] is! bool) {
      throw const FormatException('Invalid assessment attempt.');
    }
    final sessionId = row['sessionId'] as String;
    final questionId = row['questionId'] as String;
    final key = (sessionId: sessionId, questionId: questionId);
    final concept = (
      topicId: row['topicId'] as int,
      conceptId: row['conceptId'] as String,
    );
    final phase = StudyPhase.values
        .where((p) => p.name == row['phase'])
        .firstOrNull;
    final dateText = row['answeredAt'] as String;
    final date = DateTime.tryParse(dateText);
    if (!validStudyId(sessionId) ||
        !validStudyId(questionId) ||
        !seen.add(key) ||
        !isValidConceptKey(concept) ||
        phase == null ||
        date == null ||
        !date.isUtc ||
        date.toIso8601String() != dateText) {
      throw const FormatException('Invalid or duplicate assessment attempt.');
    }
    history.add(
      AssessmentAttempt(
        sessionId: sessionId,
        questionId: questionId,
        concept: concept,
        phase: phase,
        answeredAt: date,
        correct: row['correct'] as bool,
      ),
    );
  }
  return List.unmodifiable(history);
}

/// Independent of the manual `progress.json` preference and its schema.
class AssessmentHistoryStore {
  AssessmentHistoryStore({
    String? Function()? localAppData,
    AssessmentFileReplacer? replaceFile,
  }) : _localAppData =
           localAppData ?? (() => Platform.environment['LOCALAPPDATA']),
       _replaceFile = replaceFile ?? _replaceByRename;

  final String? Function() _localAppData;
  final AssessmentFileReplacer _replaceFile;
  static int _sequence = 0;

  File _file() {
    final path = _localAppData();
    if (path == null || path.trim().isEmpty) {
      throw const FileSystemException(
        'Assessment history directory unavailable.',
      );
    }
    return File(
      '$path${Platform.pathSeparator}DrivingCoach'
      '${Platform.pathSeparator}assessment-history.json',
    );
  }

  Future<AssessmentHistory> read() async {
    final file = _file();
    try {
      return decodeAssessmentHistory(await file.readAsString());
    } on FileSystemException catch (error) {
      final code = error.osError?.errorCode;
      if (code == 2 || (Platform.isWindows && code == 3)) return const [];
      rethrow;
    }
  }

  Future<void> write(AssessmentHistory history) async {
    final file = _file();
    final encoded = encodeAssessmentHistory(history);
    decodeAssessmentHistory(encoded);
    await file.parent.create(recursive: true);
    final temp = File(
      '${file.path}.$pid.${DateTime.now().microsecondsSinceEpoch}.${_sequence++}.tmp',
    );
    try {
      await temp.writeAsString(encoded, flush: true);
      await _replaceFile(temp, file);
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {
        // Best effort: never delete the prior confirmed history.
      }
    }
  }

  static Future<void> _replaceByRename(File temp, File target) async {
    await temp.rename(target.path);
  }
}
