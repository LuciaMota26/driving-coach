import 'dart:convert';

import 'package:driving_coach/topic_detail.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late String validText;
  setUpAll(() async {
    validText = await readTopicDetailAsset();
  });

  Map<String, dynamic> record() =>
      jsonDecode(validText) as Map<String, dynamic>;
  Map<String, dynamic> section(Map<String, dynamic> value) =>
      (value['sections'] as List).first as Map<String, dynamic>;
  Map<String, dynamic> concept(Map<String, dynamic> value) =>
      (section(value)['concepts'] as List).first as Map<String, dynamic>;
  Map<String, dynamic> source(Map<String, dynamic> value) =>
      (value['sources'] as List).first as Map<String, dynamic>;

  Future<TopicDetail> load(Map<String, dynamic> value, {int id = 1}) =>
      loadTopicDetail(() async => jsonEncode(value), expectedTopicId: id);

  test(
    'reads published assets and keeps original sample definitions and source',
    () async {
      for (final id in availableTopicIds) {
        final result = await loadTopicDetail(
          () => readTopicDetailAsset(topicId: id),
          expectedTopicId: id,
        );
        expect(result.topicId, id);
        expect(result.sections, isNotEmpty);
        expect(result.sources, isNotEmpty);
      }
      final result = await load(record());
      expect(
        result.sections.map((s) => s.id),
        containsAll(['calzada-y-carriles', 'acera-y-arcen']),
      );
      expect(
        result.sections.first.concepts.first.blocks.first.text,
        contains('calzada'),
      );
      expect(
        result.sources.first.citation,
        contains('Real Decreto Legislativo 6/2015'),
      );
      expect(result.sources.first.reviewDate, '2026-12-26');
      expect(() => result.sections.clear(), throwsUnsupportedError);
      expect(
        () => result.sections.first.concepts.clear(),
        throwsUnsupportedError,
      );
    },
  );

  test('can load a different catalog ID and variable section count', () async {
    final value = record()..['topicId'] = 38;
    (value['sections'] as List).removeLast();
    expect((await load(value, id: 38)).sections, hasLength(1));
  });

  test('rejects invalid ID and missing data', () async {
    await expectLater(load(record(), id: 2), throwsFormatException);
    await expectLater(load(record(), id: 39), throwsFormatException);
    await expectLater(
      loadTopicDetail(() async => '[', expectedTopicId: 1),
      throwsFormatException,
    );
    await expectLater(
      loadTopicDetail(
        () async => throw StateError('unreadable'),
        expectedTopicId: 1,
      ),
      throwsStateError,
    );
    await expectLater(
      readTopicDetailAsset(topicId: 999),
      throwsA(isA<FlutterError>()),
    );
  });

  final invalid = <String, void Function(Map<String, dynamic>)>{
    'missing overview': (v) => v.remove('overview'),
    'empty sections': (v) => v['sections'] = [],
    'wrong sections type': (v) => v['sections'] = {},
    'missing topic ID': (v) => v.remove('topicId'),
    'fractional topic ID': (v) => v['topicId'] = 1.5,
    'duplicate section': (v) => (v['sections'] as List).add(section(v)),
    'blank section ID': (v) => section(v)['id'] = ' ',
    'missing heading': (v) => section(v).remove('heading'),
    'empty concepts': (v) => section(v)['concepts'] = [],
    'duplicate concept': (v) =>
        (section(v)['concepts'] as List).add(concept(v)),
    'blank concept heading': (v) => concept(v)['heading'] = '',
    'missing blocks': (v) => concept(v).remove('blocks'),
    'unknown block': (v) => concept(v)['blocks'] = [
      {'type': 'bogus'},
    ],
    'blank text': (v) => concept(v)['blocks'] = [
      {'type': 'text', 'text': ''},
    ],
    'unknown source reference': (v) => concept(v)['sourceIds'] = ['missing'],
    'empty references': (v) => concept(v)['sourceIds'] = [],
    'missing sources': (v) => v.remove('sources'),
    'duplicate source': (v) => (v['sources'] as List).add(source(v)),
    'invalid URL': (v) => source(v)['url'] = 'http://example.org',
    'invalid review date': (v) => source(v)['reviewDate'] = '2026-02-30',
    'missing citation': (v) => source(v).remove('citation'),
    'wrong table row width': (v) => concept(v)['blocks'] = [
      {
        'type': 'table',
        'title': 'Example',
        'columns': ['A', 'B'],
        'rows': [
          ['Only one'],
        ],
      },
    ],
    'remote image': (v) => concept(v)['blocks'] = [
      {
        'type': 'diagram',
        'title': 'Example',
        'description': 'Example',
        'image': 'https://example.org/a.png',
      },
    ],
    'empty diagram': (v) => concept(v)['blocks'] = [
      {'type': 'diagram', 'title': 'Example', 'description': 'Example'},
    ],
  };
  for (final entry in invalid.entries) {
    test('rejects ${entry.key}', () async {
      final value = record();
      entry.value(value);
      await expectLater(load(value), throwsFormatException);
    });
  }

  test('parses each supported typed learning block', () async {
    final value = record();
    concept(value)['blocks'] = [
      {'type': 'text', 'text': 'Plain'},
      {
        'type': 'points',
        'title': 'Points',
        'items': ['One', 'Two'],
      },
      {'type': 'example', 'title': 'Example', 'text': 'Example text'},
      {'type': 'note', 'title': 'Note', 'text': 'Note text'},
      {
        'type': 'table',
        'title': 'Comparison',
        'columns': ['A', 'B'],
        'rows': [
          ['1', '2'],
        ],
      },
      {
        'type': 'diagram',
        'title': 'Diagram',
        'description': 'Description',
        'labels': [
          {'label': 'Part', 'explanation': 'Explanation'},
        ],
      },
    ];
    final blocks = (await load(value)).sections.first.concepts.first.blocks;
    expect(blocks.map((b) => b.type), LearningBlockType.values);
    expect(blocks[4].rows.single, ['1', '2']);
    expect(blocks[5].labels.single.explanation, 'Explanation');
  });
}
