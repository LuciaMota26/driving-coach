import 'dart:convert';
import 'dart:io';

import 'learning_progress.dart';

typedef ProgressFileReplacer = Future<void> Function(File temp, File target);

/// Encodes only explicit assessments; unseen is represented by absence.
String encodeProgress(ProgressSnapshot snapshot) => jsonEncode({
  'version': 1,
  'assessments': [
    for (final entry in snapshot.entries)
      {
        'topicId': entry.key.topicId,
        'conceptId': entry.key.conceptId,
        'state': entry.value.state.name,
        'assessedAt': entry.value.assessedAt.toUtc().toIso8601String(),
      },
  ],
});

ProgressSnapshot decodeProgress(String text) {
  final root = jsonDecode(text);
  if (root is! Map<String, dynamic> ||
      root['version'] is! int ||
      root['version'] != 1 ||
      root['assessments'] is! List) {
    throw const FormatException('Invalid progress document.');
  }
  final result = <ConceptKey, ConceptAssessment>{};
  for (final entry in root['assessments'] as List) {
    if (entry is! Map<String, dynamic> ||
        entry['topicId'] is! int ||
        entry['conceptId'] is! String ||
        entry['assessedAt'] is! String) {
      throw const FormatException('Invalid assessment.');
    }
    final key = (
      topicId: entry['topicId'] as int,
      conceptId: entry['conceptId'] as String,
    );
    final state = switch (entry['state']) {
      'learning' => ConceptState.learning,
      'mastered' => ConceptState.mastered,
      _ => throw const FormatException('Invalid assessment state.'),
    };
    final dateText = entry['assessedAt'] as String;
    final date = DateTime.tryParse(dateText);
    if (!isValidConceptKey(key) ||
        result.containsKey(key) ||
        date == null ||
        !date.isUtc ||
        date.toIso8601String() != dateText) {
      throw const FormatException('Invalid assessment key or date.');
    }
    result[key] = ConceptAssessment(state, date);
  }
  return Map.unmodifiable(result);
}

class ProgressStore {
  ProgressStore({
    String? Function()? localAppData,
    ProgressFileReplacer? replaceFile,
  }) : _localAppData =
           localAppData ?? (() => Platform.environment['LOCALAPPDATA']),
       _replaceFile = replaceFile ?? _replaceByRename;

  final String? Function() _localAppData;
  final ProgressFileReplacer _replaceFile;
  static int _sequence = 0;

  File _file() {
    final path = _localAppData();
    if (path == null || path.trim().isEmpty) {
      throw const FileSystemException('Progress directory unavailable.');
    }
    return File(
      '$path${Platform.pathSeparator}DrivingCoach'
      '${Platform.pathSeparator}progress.json',
    );
  }

  Future<ProgressSnapshot> read() async {
    final file = _file();
    try {
      return decodeProgress(await file.readAsString());
    } on FileSystemException catch (error) {
      // ENOENT / Windows ERROR_FILE_NOT_FOUND or ERROR_PATH_NOT_FOUND.
      // Other errors (e.g. permission denied) must never be treated as empty.
      final code = error.osError?.errorCode;
      if (code == 2 || (Platform.isWindows && code == 3)) {
        return const {};
      }
      rethrow;
    }
  }

  Future<void> write(ProgressSnapshot snapshot) async {
    final file = _file();
    final encoded = encodeProgress(snapshot);
    // Validate before touching the destination, including caller-supplied data.
    decodeProgress(encoded);
    await file.parent.create(recursive: true);
    final temp = File(
      '${file.path}.$pid.${DateTime.now().microsecondsSinceEpoch}'
      '.${_sequence++}.tmp',
    );
    try {
      await temp.writeAsString(encoded, flush: true);
      await _replaceFile(temp, file);
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {
        // Best effort; never remove the last saved progress file.
      }
    }
  }

  static Future<void> _replaceByRename(File temp, File target) async {
    await temp.rename(target.path);
  }
}
