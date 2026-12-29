import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:driving_coach/learning_progress.dart';
import 'package:driving_coach/main.dart';
import 'package:driving_coach/progress_controller.dart';
import 'package:driving_coach/progress_store.dart';
import 'package:driving_coach/topic_detail.dart';
import 'package:flutter_test/flutter_test.dart';

const first = (topicId: 1, conceptId: 'example');
const second = (topicId: 2, conceptId: 'example');
const obsolete = (topicId: 50, conceptId: 'old-concept');
final date = DateTime.utc(2026, 12, 28, 12);

Future<String> readAsset(int id) =>
    File('assets/topics/$id.json').readAsString();

ConceptInventory smallInventory() => ConceptInventory({
  1: {first},
  2: {second},
});

void main() {
  test('summaries count concepts once, isolate topic keys and ignore obsolete entries', () {
    final summary = summarizeMastery(
      [first, second, first],
      {
        first: ConceptAssessment(ConceptState.mastered, date),
        obsolete: ConceptAssessment(ConceptState.mastered, date),
      },
    );
    expect(summary.total, 2);
    expect(summary.mastered, 1);
    expect(summary.unseen, 1);
    expect(summary.learning, 0);
    expect(summary.fraction, 0.5);
    expect(smallInventory().overall({}), isNull);
    expect(smallInventory().forTopic(3, {}), isNull);
  });

  test(
    'inventory derives all 253 concepts from the 38 real topic assets',
    () async {
      final inventory = await loadConceptInventory(readTopic: readAsset);
      expect(inventory.topics.keys.toSet(), availableTopicIds);
      final summary = inventory.overall({})!;
      expect(summary.total, 253);
      expect(summary.unseen, 253);
      expect(summary.mastered, 0);
    },
  );

  test(
    'one invalid asset leaves other topics available without an invented total',
    () async {
      final inventory = await loadConceptInventory(
        readTopic: (id) => id == 38 ? Future.value('{}') : readAsset(id),
      );
      expect(inventory.topics, hasLength(37));
      expect(inventory.forTopic(38, {}), isNull);
      expect(inventory.forTopic(1, {})!.total, greaterThan(0));
      expect(inventory.overall({}), isNull);
    },
  );

  test('codec retains timestamps and unknown positive IDs', () {
    final decoded = decodeProgress(
      encodeProgress({
        first: ConceptAssessment(ConceptState.learning, date),
        obsolete: ConceptAssessment(ConceptState.mastered, date),
      }),
    );
    expect(decoded.keys, containsAll([first, obsolete]));
    expect(decoded[first]!.state, ConceptState.learning);
    expect(decoded[obsolete]!.assessedAt, date);
    expect(decoded[obsolete]!.assessedAt.isUtc, isTrue);
  });

  test(
    'codec rejects malformed version, keys, states, dates and duplicates',
    () {
      final valid = {
        'topicId': 1,
        'conceptId': 'example',
        'state': 'learning',
        'assessedAt': date.toIso8601String(),
      };
      for (final invalid in [
        '{',
        '[]',
        '{}',
        jsonEncode({'version': 2, 'assessments': []}),
        jsonEncode({'version': 1, 'assessments': {}}),
        for (final row in [
          {...valid, 'topicId': 0},
          {...valid, 'topicId': '1'},
          {...valid, 'conceptId': ''},
          {...valid, 'conceptId': 'Bad ID'},
          {...valid, 'state': 'unseen'},
          {...valid, 'state': 'unknown'},
          {...valid, 'assessedAt': '2026-02-31T12:00:00.000Z'},
          {...valid, 'assessedAt': '2026-12-28T12:00:00.000'},
          {...valid}..remove('assessedAt'),
        ])
          jsonEncode({
            'version': 1,
            'assessments': [row],
          }),
        jsonEncode({
          'version': 1,
          'assessments': [valid, valid],
        }),
      ]) {
        expect(
          () => decodeProgress(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
    },
  );

  group('local store', () {
    late Directory directory;
    late ProgressStore store;
    File progressFile() => File('${directory.path}/DrivingCoach/progress.json');

    setUp(() async {
      directory = await Directory.systemTemp.createTemp(
        'drivingcoach_progress_test_',
      );
      store = ProgressStore(localAppData: () => directory.path);
    });
    tearDown(() async => directory.delete(recursive: true));

    test('missing file returns empty without creating storage', () async {
      expect(await store.read(), isEmpty);
      expect(await progressFile().exists(), isFalse);
    });

    test(
      'writes and replaces a snapshot, then a different store restores it',
      () async {
        await store.write({
          first: ConceptAssessment(ConceptState.learning, date),
        });
        await store.write({
          second: ConceptAssessment(ConceptState.mastered, date),
        });
        final restored = await ProgressStore(localAppData: () => directory.path)
            .read();
        expect(restored.keys, [second]);
        expect(restored[second]!.state, ConceptState.mastered);
        await store.write({});
        expect(await store.read(), isEmpty);
      },
    );

    test('invalid file is not changed by read', () async {
      final file = progressFile();
      await file.parent.create(recursive: true);
      await file.writeAsString('not JSON');
      await expectLater(store.read(), throwsFormatException);
      expect(await file.readAsString(), 'not JSON');
    });

    test(
      'directory in place of file and unavailable data path are read errors',
      () async {
        await Directory(progressFile().path).create(recursive: true);
        await expectLater(store.read(), throwsA(isA<FileSystemException>()));
        await expectLater(
          ProgressStore(localAppData: () => null).read(),
          throwsA(isA<FileSystemException>()),
        );
      },
    );

    test(
      'failed replacement preserves old file and removes temporary file',
      () async {
        await store.write({
          first: ConceptAssessment(ConceptState.learning, date),
        });
        final before = await progressFile().readAsString();
        final failing = ProgressStore(
          localAppData: () => directory.path,
          replaceFile: (_, _) async =>
              throw const FileSystemException('blocked'),
        );
        await expectLater(
          failing.write({}),
          throwsA(isA<FileSystemException>()),
        );
        expect(await progressFile().readAsString(), before);
        expect(await progressFile().parent.list().length, 1);
      },
    );
  });

  test(
    'controller initializes once, marks, downgrades and resets the same key',
    () async {
      var reads = 0;
      var inventories = 0;
      ProgressSnapshot saved = {
        obsolete: ConceptAssessment(ConceptState.learning, date),
      };
      final controller = ProgressController(
        readProgress: () async {
          reads++;
          return saved;
        },
        writeProgress: (next) async {
          saved = next;
        },
        readInventory: () async {
          inventories++;
          return smallInventory();
        },
        now: () => date,
      );
      addTearDown(controller.dispose);
      expect(controller.stateFor(first), isNull);
      await controller.initialize();
      await controller.initialize();
      expect([reads, inventories], [1, 1]);
      expect(controller.stateFor(first), ConceptState.unseen);
      expect(await controller.assess(first, ConceptState.mastered), isTrue);
      expect(controller.forTopic(1)!.mastered, 1);
      expect(controller.stateFor(second), ConceptState.unseen);
      expect(saved[first]!.assessedAt, date);
      expect(await controller.assess(first, ConceptState.learning), isTrue);
      expect(controller.forTopic(1)!.learning, 1);
      expect(await controller.assess(first, ConceptState.unseen), isTrue);
      expect(saved.keys, [obsolete]);
    },
  );

  test(
    'failed read disables edits and does not invent a summary or write',
    () async {
      var writes = 0;
      final controller = ProgressController(
        readProgress: () async => throw const FormatException('bad file'),
        writeProgress: (_) async {
          writes++;
        },
        readInventory: () async => smallInventory(),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      expect(controller.unavailable, isTrue);
      expect(controller.canAssess, isFalse);
      expect(controller.forTopic(1), isNull);
      expect(await controller.assess(first, ConceptState.mastered), isFalse);
      expect(writes, 0);
    },
  );

  test('detail remains assessable while inventory is missing', () async {
    final detail = await loadTopicDetail(
      () => readAsset(1),
      expectedTopicId: 1,
    );
    final key = conceptKeys(detail).first;
    final controller = ProgressController(
      readProgress: () async => {},
      writeProgress: (_) async {},
      readInventory: () async => throw StateError('unavailable'),
    );
    addTearDown(controller.dispose);
    await controller.initialize();
    expect(controller.overall, isNull);
    expect(controller.forTopic(1), isNull);
    expect(controller.forDetail(detail)!.mastered, 0);
    expect(await controller.assess(key, ConceptState.mastered), isTrue);
    expect(controller.forDetail(detail)!.mastered, 1);
  });

  test(
    'only one save in flight; failed write retains state and permits retry',
    () async {
      final attempted = Completer<void>();
      final pending = Completer<void>();
      var writes = 0;
      final controller = ProgressController(
        readProgress: () async => {},
        writeProgress: (_) async {
          if (++writes == 1) {
            attempted.complete();
            await pending.future;
          }
        },
        readInventory: () async => smallInventory(),
      );
      addTearDown(controller.dispose);
      await controller.initialize();
      final saving = controller.assess(first, ConceptState.mastered);
      await attempted.future;
      expect(controller.saving, isTrue);
      expect(controller.stateFor(first), ConceptState.unseen);
      expect(await controller.assess(second, ConceptState.learning), isFalse);
      expect(writes, 1);
      pending.completeError(StateError('blocked'));
      expect(await saving, isFalse);
      expect(controller.saveFailed, isTrue);
      expect(controller.stateFor(first), ConceptState.unseen);
      expect(await controller.assess(first, ConceptState.mastered), isTrue);
      expect(controller.saveFailed, isFalse);
      expect(controller.stateFor(first), ConceptState.mastered);
    },
  );

  testWidgets('normal app exit waits for a pending progress write', (
    tester,
  ) async {
    final pending = Completer<void>();
    final controller = ProgressController(
      readProgress: () async => {},
      writeProgress: (_) => pending.future,
      readInventory: () async => smallInventory(),
    );
    await tester.pumpWidget(DrivingCoachApp(progressController: controller));
    await tester.pumpAndSettle();
    final save = controller.assess(first, ConceptState.mastered);
    var exited = false;
    final exit = tester.binding.handleRequestAppExit().then((result) {
      exited = true;
      return result;
    });
    await tester.pump();
    expect(exited, isFalse);
    pending.complete();
    await tester.pump();
    expect(await save, isTrue);
    expect(await exit, AppExitResponse.exit);
  });
}
