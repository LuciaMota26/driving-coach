import 'dart:convert';
import 'dart:io';

import 'package:driving_coach/theme_preference.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

String _join(String directory, String name) {
  if (directory.endsWith(Platform.pathSeparator) ||
      directory.endsWith('/') ||
      directory.endsWith('\\')) {
    return '$directory$name';
  }
  return '$directory${Platform.pathSeparator}$name';
}

Future<Directory> _createLocalAppData() async {
  final Directory directory = await Directory.systemTemp.createTemp(
    'driving_coach_theme_preference_test_',
  );
  addTearDown(() async {
    try {
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    } catch (_) {
      // Temporary test cleanup is best effort on Windows.
    }
  });
  return directory;
}

Directory _dataDirectory(Directory localAppData) {
  return Directory(_join(localAppData.path, 'DrivingCoach'));
}

File _preferenceFile(Directory localAppData) {
  return File(_join(_dataDirectory(localAppData).path, 'theme-mode.txt'));
}

ThemePreference _preference(Directory localAppData) {
  return ThemePreference(localAppData: () => localAppData.path);
}

List<String> _leafNames(List<FileSystemEntity> entities) {
  return entities
      .map(
        (FileSystemEntity entity) => entity.path
            .split(RegExp(r'[\\/]'))
            .where((String part) => part.isNotEmpty)
            .last,
      )
      .toList()
    ..sort();
}

void main() {
  test(
    'fresh readers restore each exact token with no other persisted fields',
    () async {
      final Directory localAppData = await _createLocalAppData();
      final Directory dataDirectory = _dataDirectory(localAppData);
      final File preferenceFile = _preferenceFile(localAppData);

      const Map<ThemeMode, String> expectedTokens = <ThemeMode, String>{
        ThemeMode.system: 'system',
        ThemeMode.light: 'light',
        ThemeMode.dark: 'dark',
      };

      expect(expectedTokens.keys, hasLength(3));
      for (final MapEntry<ThemeMode, String> entry in expectedTokens.entries) {
        await _preference(localAppData).write(entry.key);

        expect(
          await preferenceFile.readAsBytes(),
          orderedEquals(utf8.encode(entry.value)),
          reason: 'exact token bytes for ${entry.key.name}',
        );
        expect(
          await _preference(localAppData).read(),
          entry.key,
          reason: 'fresh reader for ${entry.key.name}',
        );
        expect(_leafNames(await localAppData.list().toList()), <String>[
          'DrivingCoach',
        ], reason: 'no fields beside the DrivingCoach preference directory');
        expect(_leafNames(await dataDirectory.list().toList()), <String>[
          'theme-mode.txt',
        ], reason: 'no fields beside the mode token');
      }
    },
  );

  test('missing storage defaults to System without startup writes', () async {
    final Directory localAppData = await _createLocalAppData();

    expect(await _preference(localAppData).read(), ThemeMode.system);

    expect(await localAppData.list().toList(), isEmpty);
    expect(await _dataDirectory(localAppData).exists(), isFalse);
    expect(await _preferenceFile(localAppData).exists(), isFalse);
  });

  test(
    'unavailable data directory reads as System and reports writes as failures',
    () async {
      final List<String?> unavailableValues = <String?>[null, '', '   '];
      for (final String? value in unavailableValues) {
        final ThemePreference preference = ThemePreference(
          localAppData: () => value,
        );
        expect(await preference.read(), ThemeMode.system);
        await expectLater(
          preference.write(ThemeMode.light),
          throwsA(isA<FileSystemException>()),
        );
      }

      final ThemePreference throwingResolver = ThemePreference(
        localAppData: () => throw StateError('unavailable'),
      );
      expect(await throwingResolver.read(), ThemeMode.system);
      await expectLater(
        throwingResolver.write(ThemeMode.dark),
        throwsA(isA<StateError>()),
      );
    },
  );

  test(
    'empty, unknown, malformed and invalid UTF-8 tokens fall back untouched',
    () async {
      final Directory localAppData = await _createLocalAppData();
      final Directory dataDirectory = _dataDirectory(localAppData);
      await dataDirectory.create(recursive: true);
      final File preferenceFile = _preferenceFile(localAppData);

      final Map<String, List<int>> invalidContents = <String, List<int>>{
        'empty': <int>[],
        'unknown': utf8.encode('sepia'),
        'uppercase': utf8.encode('Light'),
        'trailing newline': utf8.encode('light\n'),
        'padded': utf8.encode(' dark '),
        'system with CRLF': utf8.encode('system\r\n'),
        'invalid UTF-8': <int>[0xFF, 0xFE],
        'bad UTF-8 continuation': <int>[0xC3, 0x28],
      };

      for (final MapEntry<String, List<int>> entry in invalidContents.entries) {
        await preferenceFile.writeAsBytes(entry.value, flush: true);

        expect(
          await _preference(localAppData).read(),
          ThemeMode.system,
          reason: entry.key,
        );
        expect(
          await preferenceFile.readAsBytes(),
          orderedEquals(entry.value),
          reason: '${entry.key} must not be repaired, deleted or overwritten',
        );
        expect(_leafNames(await dataDirectory.list().toList()), <String>[
          'theme-mode.txt',
        ], reason: '${entry.key} must not leave extra files');
      }
    },
  );

  test(
    'explicit selection replaces bad data when storage is writable',
    () async {
      final Directory localAppData = await _createLocalAppData();
      final Directory dataDirectory = _dataDirectory(localAppData);
      await dataDirectory.create(recursive: true);
      final File preferenceFile = _preferenceFile(localAppData);

      final List<({String name, List<int> bytes, ThemeMode selected})>
      badCases = <({String name, List<int> bytes, ThemeMode selected})>[
        (
          name: 'unknown token',
          bytes: utf8.encode('sepia'),
          selected: ThemeMode.light,
        ),
        (
          name: 'invalid UTF-8',
          bytes: <int>[0xFF, 0xFE],
          selected: ThemeMode.dark,
        ),
      ];

      for (final badCase in badCases) {
        await preferenceFile.writeAsBytes(badCase.bytes, flush: true);
        expect(
          await _preference(localAppData).read(),
          ThemeMode.system,
          reason: badCase.name,
        );

        await _preference(localAppData).write(badCase.selected);

        final String token = switch (badCase.selected) {
          ThemeMode.system => 'system',
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
        };
        expect(
          await preferenceFile.readAsBytes(),
          orderedEquals(utf8.encode(token)),
          reason: 'replacement token for ${badCase.name}',
        );
        expect(
          await _preference(localAppData).read(),
          badCase.selected,
          reason: 'fresh reader after replacing ${badCase.name}',
        );
        expect(_leafNames(await dataDirectory.list().toList()), <String>[
          'theme-mode.txt',
        ]);
      }
    },
  );

  test('read errors fall back to System and leave storage untouched', () async {
    final Directory localAppData = await _createLocalAppData();
    final Directory dataDirectory = _dataDirectory(localAppData);
    await dataDirectory.create(recursive: true);
    final Directory blockedPreferencePath = Directory(
      _preferenceFile(localAppData).path,
    );
    await blockedPreferencePath.create();

    expect(await _preference(localAppData).read(), ThemeMode.system);
    expect(await blockedPreferencePath.exists(), isTrue);
    expect(_leafNames(await dataDirectory.list().toList()), <String>[
      'theme-mode.txt',
    ]);
  });

  test('failed replacement is reported, keeps the prior token and cleans up its temporary file', () async {
    final Directory localAppData = await _createLocalAppData();
    final Directory dataDirectory = _dataDirectory(localAppData);
    final File preferenceFile = _preferenceFile(localAppData);

    await _preference(localAppData).write(ThemeMode.light);
    expect(
      await preferenceFile.readAsBytes(),
      orderedEquals(utf8.encode('light')),
    );

    File? temporaryFileAtReplacement;
    final ThemePreference failingPreference = ThemePreference(
      localAppData: () => localAppData.path,
      replaceFile: (File temporaryFile, File destinationFile) async {
        temporaryFileAtReplacement = temporaryFile;
        expect(temporaryFile.parent.path, destinationFile.parent.path);
        expect(temporaryFile.path, isNot(destinationFile.path));
        expect(await temporaryFile.exists(), isTrue);
        expect(
          await temporaryFile.readAsBytes(),
          orderedEquals(utf8.encode('dark')),
        );
        expect(await destinationFile.exists(), isTrue);
        expect(
          await destinationFile.readAsBytes(),
          orderedEquals(utf8.encode('light')),
        );
        throw const FileSystemException('simulated replacement failure');
      },
    );

    await expectLater(
      failingPreference.write(ThemeMode.dark),
      throwsA(isA<FileSystemException>()),
    );

    expect(temporaryFileAtReplacement, isNotNull);
    expect(await temporaryFileAtReplacement!.exists(), isFalse);
    expect(
      await preferenceFile.readAsBytes(),
      orderedEquals(utf8.encode('light')),
    );
    expect(await _preference(localAppData).read(), ThemeMode.light);
    expect(_leafNames(await dataDirectory.list().toList()), <String>[
      'theme-mode.txt',
    ]);
  });

  test(
    'write reports failure when the data directory cannot be created',
    () async {
      final Directory localAppData = await _createLocalAppData();
      final File blockingFile = File(_join(localAppData.path, 'blocked'));
      await blockingFile.writeAsString('keep', flush: true);

      final ThemePreference preference = ThemePreference(
        localAppData: () => blockingFile.path,
      );
      await expectLater(
        preference.write(ThemeMode.dark),
        throwsA(isA<FileSystemException>()),
      );

      expect(await blockingFile.readAsString(), 'keep');
      expect(_leafNames(await localAppData.list().toList()), <String>[
        'blocked',
      ]);
    },
  );
}
