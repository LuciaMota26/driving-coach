import 'dart:convert';

import 'package:driving_coach/syllabus_catalog.dart';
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
    validText = await readSyllabusCatalogAsset();
  });

  Future<List<SyllabusSection>> loadText(String text) {
    return loadSyllabusCatalog(() async => text);
  }

  Map<String, dynamic> catalogCopy() {
    return jsonDecode(validText) as Map<String, dynamic>;
  }

  List<dynamic> sectionsOf(Map<String, dynamic> catalog) {
    return catalog['sections'] as List<dynamic>;
  }

  Map<String, dynamic> sectionAt(Map<String, dynamic> catalog, int index) {
    return sectionsOf(catalog)[index] as Map<String, dynamic>;
  }

  List<dynamic> topicsOf(Map<String, dynamic> catalog, int sectionIndex) {
    return sectionAt(catalog, sectionIndex)['topics'] as List<dynamic>;
  }

  Map<String, dynamic> topicAt(
    Map<String, dynamic> catalog,
    int sectionIndex,
    int topicIndex,
  ) {
    return topicsOf(catalog, sectionIndex)[topicIndex] as Map<String, dynamic>;
  }

  Future<void> expectFormatFailure(
    Future<List<SyllabusSection>> Function() load,
  ) {
    return expectLater(load(), throwsA(isA<FormatException>()));
  }

  Future<void> expectInvalidCatalog(String text) {
    return expectFormatFailure(() => loadText(text));
  }

  group('valid catalog loading', () {
    test('loads the registered bundled asset in order', () async {
      final sections = await loadSyllabusCatalog(readSyllabusCatalogAsset);

      expect(sections, hasLength(5));
      expect(sections.map((section) => section.label).toList(), [
        'SECCIÓN 1',
        'SECCIÓN 2',
        'SECCIÓN 3',
        'SECCIÓN 4',
        'SECCIÓN 5',
      ]);
      expect(
        sections.map((section) => section.heading.trim().isNotEmpty).toList(),
        everyElement(isTrue),
      );
      expect(
        sections.map((section) {
          return section.topics.map((topic) => topic.id).toList();
        }).toList(),
        [
          [1, 2, 3, 4, 5, 6, 7, 8],
          [9, 10, 11, 12, 13, 14, 15],
          [16, 17, 18, 19, 20, 21, 22],
          [23, 24, 25, 26, 27, 28, 29],
          [30, 31, 32, 33, 34, 35, 36, 37, 38],
        ],
      );

      final topics = sections.expand((section) => section.topics).toList();
      expect(topics, hasLength(38));
      expect(
        topics.map((topic) => topic.title.trim().isNotEmpty).toList(),
        everyElement(isTrue),
      );
    });

    test('returns immutable section and topic collections', () async {
      final sections = await loadSyllabusCatalog(readSyllabusCatalogAsset);

      expect(() => sections.add(sections.first), throwsUnsupportedError);
      expect(
        () => sections.first.topics.add(
          const SyllabusTopic(id: 99, title: 'Extra'),
        ),
        throwsUnsupportedError,
      );
    });
  });

  group('read failures', () {
    test('rejects a missing asset from the production reader', () async {
      final bundle = _TestAssetBundle();

      await expectLater(
        loadSyllabusCatalog(() => readSyllabusCatalogAsset(bundle: bundle)),
        throwsA(isA<FlutterError>()),
      );
    });

    test('rejects an unreadable existing asset before parsing', () async {
      final bundle = _TestAssetBundle(
        entries: {syllabusCatalogAssetPath: validText},
        loadError: Exception('simulated read error'),
      );

      await expectLater(
        loadSyllabusCatalog(() => readSyllabusCatalogAsset(bundle: bundle)),
        throwsA(
          isA<Exception>().having(
            (error) => error.toString(),
            'message',
            contains('simulated read error'),
          ),
        ),
      );
    });
  });

  group('document and container validation', () {
    test('rejects malformed JSON', () {
      final trimmed = validText.trimRight();
      final truncated = trimmed.substring(0, trimmed.length - 1);

      return expectInvalidCatalog(truncated);
    });

    test('rejects empty text', () => expectInvalidCatalog(''));

    test('rejects a decoded empty catalog', () {
      return expectInvalidCatalog(jsonEncode({'sections': []}));
    });

    test('rejects a missing sections field', () {
      return expectInvalidCatalog(jsonEncode(<String, dynamic>{}));
    });

    test('rejects a non-object root', () {
      return expectInvalidCatalog(jsonEncode([]));
    });

    test('rejects non-list sections', () {
      return expectInvalidCatalog(
        jsonEncode({'sections': <String, dynamic>{}}),
      );
    });

    test('rejects a non-object section', () {
      final catalog = catalogCopy();
      sectionsOf(catalog)[0] = 'not an object';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects non-list topics', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0)['topics'] = 'not a list';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a non-object topic', () {
      final catalog = catalogCopy();
      topicsOf(catalog, 0)[0] = 'not an object';

      return expectInvalidCatalog(jsonEncode(catalog));
    });
  });

  group('section validation', () {
    test('rejects fewer than five sections', () {
      final catalog = catalogCopy();
      sectionsOf(catalog).removeLast();

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects more than five sections', () {
      final catalog = catalogCopy();
      sectionsOf(catalog).add(sectionsOf(catalogCopy())[4]);

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a missing label', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0).remove('label');

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a blank label', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0)['label'] = ' \t ';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a non-string label', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0)['label'] = 1;

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a missing heading', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0).remove('heading');

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a blank heading', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0)['heading'] = '   ';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a non-string heading', () {
      final catalog = catalogCopy();
      sectionAt(catalog, 0)['heading'] = false;

      return expectInvalidCatalog(jsonEncode(catalog));
    });
  });

  group('topic and completeness validation', () {
    test('rejects a missing identifier', () {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0).remove('id');

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a non-integer identifier', () {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0)['id'] = '1';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a fractional identifier', () {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0)['id'] = 1.5;

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a missing title', () {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0).remove('title');

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects an empty title', () {
      final catalog = catalogCopy();
      topicAt(catalog, 2, 0)['title'] = '';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a whitespace-only title', () {
      final catalog = catalogCopy();
      topicAt(catalog, 2, 1)['title'] = ' \t ';

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a non-string title', () {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 0)['title'] = 7;

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a duplicate identifier preserving record count', () {
      final catalog = catalogCopy();
      topicAt(catalog, 0, 1)['id'] = 1;

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects reordered identifiers', () {
      final catalog = catalogCopy();
      final first = topicAt(catalog, 1, 0);
      final second = topicAt(catalog, 1, 1);
      final firstId = first['id'];
      first['id'] = second['id'];
      second['id'] = firstId;

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects an out-of-range identifier', () {
      final catalog = catalogCopy();
      topicAt(catalog, 4, 8)['id'] = 39;

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a valid 37-topic subset', () {
      final catalog = catalogCopy();
      topicsOf(catalog, 4).removeLast();

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects an extra topic', () {
      final catalog = catalogCopy();
      topicsOf(catalog, 4).add({'id': 39, 'title': 'Extra'});

      return expectInvalidCatalog(jsonEncode(catalog));
    });

    test('rejects a defect in the last section without a partial catalog', () {
      final catalog = catalogCopy();
      topicAt(catalog, 4, 8).remove('title');

      return expectInvalidCatalog(jsonEncode(catalog));
    });
  });
}
