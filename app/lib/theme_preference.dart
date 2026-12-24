import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

/// Replaces [destinationFile] with [temporaryFile].
typedef ThemePreferenceFileReplacer = Future<void> Function(
  File temporaryFile,
  File destinationFile,
);

/// Reads and writes the single DrivingCoach theme preference file.
///
/// The preference is stored as one exact lowercase token in
/// `%LOCALAPPDATA%\DrivingCoach\theme-mode.txt`.
class ThemePreference {
  ThemePreference({
    String? Function()? localAppData,
    ThemePreferenceFileReplacer? replaceFile,
  }) : _localAppData = localAppData ?? _platformLocalAppData,
       _replaceFile = replaceFile ?? _replaceByRename;

  static const String _dataDirectoryName = 'DrivingCoach';
  static const String _fileName = 'theme-mode.txt';

  static final Random _random = Random();
  static int _temporarySequence = 0;

  final String? Function() _localAppData;
  final ThemePreferenceFileReplacer _replaceFile;

  static String? _platformLocalAppData() {
    final String? path = Platform.environment['LOCALAPPDATA'];
    if (path == null || path.trim().isEmpty) {
      return null;
    }
    return path;
  }

  String? _dataDirectoryPath() {
    final String? localAppData = _localAppData();
    if (localAppData == null || localAppData.trim().isEmpty) {
      return null;
    }
    return _joinPath(localAppData, _dataDirectoryName);
  }

  File _preferenceFile(String dataDirectoryPath) {
    return File(_joinPath(dataDirectoryPath, _fileName));
  }

  /// Reads the saved mode, falling back to [ThemeMode.system] without writing
  /// to storage when the file is missing, unreadable or not a valid token.
  Future<ThemeMode> read() async {
    try {
      final String? dataDirectoryPath = _dataDirectoryPath();
      if (dataDirectoryPath == null) {
        return ThemeMode.system;
      }
      final List<int> bytes = await _preferenceFile(dataDirectoryPath)
          .readAsBytes();
      return switch (utf8.decode(bytes)) {
        'system' => ThemeMode.system,
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };
    } catch (_) {
      return ThemeMode.system;
    }
  }

  /// Writes the exact lowercase token for [mode] through a flushed temporary
  /// sibling file and replaces the preference file without pre-deleting it.
  ///
  /// Throws if the data directory is unavailable or any write/replace step
  /// fails. Any temporary file is removed on failure when possible.
  Future<void> write(ThemeMode mode) async {
    final String token = switch (mode) {
      ThemeMode.system => 'system',
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
    };

    File? temporaryFile;
    try {
      final String? dataDirectoryPath = _dataDirectoryPath();
      if (dataDirectoryPath == null) {
        throw const FileSystemException(
          'Theme preference data directory is unavailable.',
        );
      }

      final Directory dataDirectory = Directory(dataDirectoryPath);
      await dataDirectory.create(recursive: true);

      temporaryFile = File(_temporaryFilePath(dataDirectoryPath));
      await temporaryFile.writeAsString(token, encoding: utf8, flush: true);
      await _replaceFile(temporaryFile, _preferenceFile(dataDirectoryPath));
    } catch (_) {
      final File? failedTemporaryFile = temporaryFile;
      if (failedTemporaryFile != null) {
        try {
          if (await failedTemporaryFile.exists()) {
            await failedTemporaryFile.delete();
          }
        } catch (_) {
          // Best-effort cleanup; preserve the original write failure.
        }
      }
      rethrow;
    }
  }

  static String _temporaryFilePath(String dataDirectoryPath) {
    final int sequence = _temporarySequence++;
    final int timestamp = DateTime.now().microsecondsSinceEpoch;
    final int nonce = _random.nextInt(0x7fffffff);
    return _joinPath(
      dataDirectoryPath,
      '$_fileName.$pid.$timestamp.$sequence.$nonce.tmp',
    );
  }

  static Future<void> _replaceByRename(
    File temporaryFile,
    File destinationFile,
  ) async {
    await temporaryFile.rename(destinationFile.path);
  }

  static String _joinPath(String directory, String name) {
    if (directory.endsWith(Platform.pathSeparator) ||
        directory.endsWith('/') ||
        directory.endsWith('\\')) {
      return '$directory$name';
    }
    return '$directory${Platform.pathSeparator}$name';
  }
}
