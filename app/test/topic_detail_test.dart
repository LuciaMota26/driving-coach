import 'dart:convert';

import 'package:driving_coach/topic_detail.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestAssetBundle extends CachingAssetBundle {
  _TestAssetBundle({this.entries = const <String, String>{}, this.loadError});

  final Map<String, String> entries;
  final Object? loadError;

  @override
  Future<ByteData> load(String key) async {
    final error = loadError;
    if (error != null) {
      throw error;
    }

    final content = entries[key];
    if (content == null) {
      throw FlutterError('Unable to load asset: "$key".');
    }

    return ByteData.sublistView(Uint8List.fromList(utf8.encode(content)));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String validText;

  setUpAll(() async {
    rootBundle.evict(topicDetailAssetPath);
    validText = await readTopicDetailAsset();
    rootBundle.evict(topicDetailAssetPath);
  });

  Future<TopicDetail> loadText(
    String text, {
    int expectedTopicId = topicDetailTopicId,
  }) {
    return loadTopicDetail(() async => text, expectedTopicId: expectedTopicId);
  }

  Map<String, dynamic> detailCopy() {
    return jsonDecode(validText) as Map<String, dynamic>;
  }

  List<dynamic> sectionsOf(Map<String, dynamic> detail) {
    return detail['sections'] as List<dynamic>;
  }

  Map<String, dynamic> sectionAt(Map<String, dynamic> detail, int index) {
    return sectionsOf(detail)[index] as Map<String, dynamic>;
  }

  Map<String, dynamic> sourceOf(Map<String, dynamic> detail) {
    return detail['source'] as Map<String, dynamic>;
  }

  Future<void> expectFormatFailure(Future<TopicDetail> Function() load) {
    return expectLater(load(), throwsA(isA<FormatException>()));
  }

  Future<void> expectInvalidDetail(String text) {
    return expectFormatFailure(() => loadText(text));
  }

  group('valid bundled sample', () {
    test('loads the registered UTF-8 lesson 1 sample in order', () async {
      final detail = await loadTopicDetail(readTopicDetailAsset);

      expect(detail.topicId, 1);
      expect(detail.sections, hasLength(2));
      expect(detail.sections.map((section) => section.id).toList(), <String>[
        'calzada-y-carriles',
        'acera-y-arcen',
      ]);
      expect(
        detail.sections.map((section) => section.heading).toList(),
        <String>['La calzada y los carriles', 'La acera y el arcén'],
      );
      expect(detail.sections[0].body, contains('calzada'));
      expect(detail.sections[0].body, contains('carril'));
      expect(detail.sections[0].body, contains('marcas viales'));
      expect(detail.sections[0].body, isNot(contains('Ejemplo:')));
      expect(detail.sections[1].body, contains('acera'));
      expect(detail.sections[1].body, contains('arcén'));
      expect(detail.sections[1].body, contains('peatones'));
      expect(detail.sections[1].body, contains('Ejemplo:'));
      expect(detail.sections[1].body, contains('circunstancias excepcionales'));
      expect(
        detail.source.citation,
        contains('Real Decreto Legislativo 6/2015'),
      );
      expect(detail.source.citation, contains('anexo I'));
      expect(detail.source.citation, contains('55, 56, 58 y 61'));
      expect(
        detail.source.url,
        'https://www.boe.es/buscar/act.php?id=BOE-A-2015-11722'
        '&p=20260626&tn=1#ani',
      );
      expect(detail.source.editionDate, '2026-06-26');
      expect(detail.source.reviewDate, '2026-12-26');
    });

    test('keeps the title and number out of the detail asset', () {
      final decoded = detailCopy();
      expect(decoded.keys.toSet(), <String>{'topicId', 'sections', 'source'});
      for (final section in decoded['sections'] as List<dynamic>) {
        expect((section as Map<String, dynamic>).keys.toSet(), <String>{
          'id',
          'heading',
          'body',
        });
      }
      expect(sourceOf(decoded).keys.toSet(), <String>{
        'citation',
        'url',
        'editionDate',
        'reviewDate',
      });
    });

    test('returns an immutable section collection', () async {
      final detail = await loadTopicDetail(readTopicDetailAsset);

      expect(
        () => detail.sections.add(detail.sections.first),
        throwsUnsupportedError,
      );
    });
  });

  group('read failures', () {
    test('rejects a missing asset from the production reader', () async {
      final bundle = _TestAssetBundle();

      await expectLater(
        loadTopicDetail(() => readTopicDetailAsset(bundle: bundle)),
        throwsA(isA<FlutterError>()),
      );
    });

    test('rejects an unreadable existing asset before parsing', () async {
      final bundle = _TestAssetBundle(
        entries: {topicDetailAssetPath: validText},
        loadError: Exception('simulated topic read error'),
      );

      await expectLater(
        loadTopicDetail(() => readTopicDetailAsset(bundle: bundle)),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('simulated topic read error'),
          ),
        ),
      );
    });

    test('rejects a failed asset read', () async {
      await expectLater(
        loadTopicDetail(() async => throw StateError('read failed')),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('document and identifier validation', () {
    test('rejects malformed JSON', () {
      final trimmed = validText.trimRight();
      return expectInvalidDetail(trimmed.substring(0, trimmed.length - 1));
    });

    test('rejects empty text', () => expectInvalidDetail(''));

    test('rejects a non-object root', () {
      return expectInvalidDetail(jsonEncode(<dynamic>[]));
    });

    test('rejects a missing topicId', () {
      final detail = detailCopy();
      detail.remove('topicId');
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-integer topicId', () {
      final detail = detailCopy();
      detail['topicId'] = '1';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a fractional topicId', () {
      final detail = detailCopy();
      detail['topicId'] = 1.5;
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a mismatched topicId', () {
      final detail = detailCopy();
      detail['topicId'] = 2;
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects an unsupported requested topic ID', () {
      return expectFormatFailure(() => loadText(validText, expectedTopicId: 2));
    });
  });

  group('section validation', () {
    test('rejects a missing sections field', () {
      final detail = detailCopy();
      detail.remove('sections');
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects non-list sections', () {
      final detail = detailCopy();
      detail['sections'] = <String, dynamic>{};
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects empty sections', () {
      final detail = detailCopy();
      detail['sections'] = <dynamic>[];
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects an incomplete one-section record', () {
      final detail = detailCopy();
      sectionsOf(detail).removeLast();
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects an extra section', () {
      final detail = detailCopy();
      sectionsOf(detail).add(<String, dynamic>{
        'id': 'extra',
        'heading': 'Extra',
        'body': 'Contenido adicional.',
      });
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-object section', () {
      final detail = detailCopy();
      sectionsOf(detail)[0] = 'not an object';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a missing section id', () {
      final detail = detailCopy();
      sectionAt(detail, 0).remove('id');
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects an empty section id', () {
      final detail = detailCopy();
      sectionAt(detail, 0)['id'] = '';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a whitespace-only section id', () {
      final detail = detailCopy();
      sectionAt(detail, 0)['id'] = ' \t ';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-string section id', () {
      final detail = detailCopy();
      sectionAt(detail, 0)['id'] = 1;
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects duplicate section ids', () {
      final detail = detailCopy();
      sectionAt(detail, 1)['id'] = sectionAt(detail, 0)['id'];
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a missing section heading', () {
      final detail = detailCopy();
      sectionAt(detail, 0).remove('heading');
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a blank section heading', () {
      final detail = detailCopy();
      sectionAt(detail, 1)['heading'] = ' \n ';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-string section heading', () {
      final detail = detailCopy();
      sectionAt(detail, 0)['heading'] = false;
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a missing section body', () {
      final detail = detailCopy();
      sectionAt(detail, 1).remove('body');
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a blank section body', () {
      final detail = detailCopy();
      sectionAt(detail, 0)['body'] = '  ';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-string section body', () {
      final detail = detailCopy();
      sectionAt(detail, 1)['body'] = 7;
      return expectInvalidDetail(jsonEncode(detail));
    });
  });

  group('source validation', () {
    test('rejects a missing source', () {
      final detail = detailCopy();
      detail.remove('source');
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-object source', () {
      final detail = detailCopy();
      detail['source'] = 'BOE';
      return expectInvalidDetail(jsonEncode(detail));
    });

    for (final key in const <String>[
      'citation',
      'url',
      'editionDate',
      'reviewDate',
    ]) {
      test('rejects a missing source $key', () {
        final detail = detailCopy();
        sourceOf(detail).remove(key);
        return expectInvalidDetail(jsonEncode(detail));
      });

      test('rejects a blank source $key', () {
        final detail = detailCopy();
        sourceOf(detail)[key] = '  ';
        return expectInvalidDetail(jsonEncode(detail));
      });

      test('rejects a non-string source $key', () {
        final detail = detailCopy();
        sourceOf(detail)[key] = 5;
        return expectInvalidDetail(jsonEncode(detail));
      });
    }

    test('rejects a relative source URL', () {
      final detail = detailCopy();
      sourceOf(detail)['url'] = '/buscar/act.php';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-https source URL', () {
      final detail = detailCopy();
      sourceOf(detail)['url'] = 'http://www.boe.es/buscar/act.php#ani';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects an unanchored source URL', () {
      final detail = detailCopy();
      sourceOf(detail)['url'] = 'https://www.boe.es/buscar/act.php';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-ISO edition date', () {
      final detail = detailCopy();
      sourceOf(detail)['editionDate'] = '26/06/2026';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects an impossible calendar edition date', () {
      final detail = detailCopy();
      sourceOf(detail)['editionDate'] = '2026-02-30';
      return expectInvalidDetail(jsonEncode(detail));
    });

    test('rejects a non-ISO review date', () {
      final detail = detailCopy();
      sourceOf(detail)['reviewDate'] = '2026-12-26T00:00:00';
      return expectInvalidDetail(jsonEncode(detail));
    });
  });
}
