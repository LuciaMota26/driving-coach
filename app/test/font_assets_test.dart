import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _fontFamilies = <String, ({String asset, int size})>{
  'Bodoni Moda': (
    asset: 'assets/fonts/bodonimoda/BodoniModa[opsz,wght].ttf',
    size: 162104,
  ),
  'Inter': (asset: 'assets/fonts/inter/Inter[opsz,wght].ttf', size: 876576),
};

const _noticeAssets = <String>[
  'assets/fonts/bodonimoda/OFL.txt',
  'assets/fonts/inter/OFL.txt',
];

Map<String, ({int offset, int length})> _tableDirectory(ByteData data) {
  final numTables = data.getUint16(4);
  final tables = <String, ({int offset, int length})>{};
  for (var i = 0; i < numTables; i++) {
    final record = 12 + i * 16;
    final tag = String.fromCharCodes(
      Uint8List.sublistView(data, record, record + 4),
    );
    tables[tag] = (
      offset: data.getUint32(record + 8),
      length: data.getUint32(record + 12),
    );
  }
  return tables;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('both upright variable faces are bundled as valid TTF assets', () async {
    for (final MapEntry(key: family, value: face) in _fontFamilies.entries) {
      final data = await rootBundle.load(face.asset);

      expect(data.lengthInBytes, face.size, reason: family);
      expect(
        data.getUint32(0),
        0x00010000,
        reason: '$family must be a TrueType font',
      );
      final tables = _tableDirectory(data);
      final fvar = tables['fvar'];
      expect(fvar, isNotNull, reason: '$family must be a variable font');
      final axisCount = data.getUint16(fvar!.offset + 8);
      final axisSize = data.getUint16(fvar.offset + 10);
      final axesArrayOffset = data.getUint16(fvar.offset + 4);
      final axes = <String>[
        for (var i = 0; i < axisCount; i++)
          String.fromCharCodes(
            Uint8List.sublistView(
              data,
              fvar.offset + axesArrayOffset + i * axisSize,
              fvar.offset + axesArrayOffset + i * axisSize + 4,
            ),
          ),
      ];
      expect(axes, containsAll(<String>['opsz', 'wght']), reason: family);

      final post = tables['post'];
      expect(post, isNotNull, reason: '$family must contain a post table');
      expect(
        data.getInt32(post!.offset + 4),
        0,
        reason: '$family must be upright',
      );
    }
  });

  test(
    'FontManifest registers exactly the bundled upright face per family',
    () async {
      final manifest = jsonDecode(
        await rootBundle.loadString('FontManifest.json'),
      ) as List<dynamic>;
      final byFamily = <String, List<dynamic>>{
        for (final entry in manifest.cast<Map<String, dynamic>>())
          entry['family'] as String: entry['fonts'] as List<dynamic>,
      };

      for (final MapEntry(key: family, value: face) in _fontFamilies.entries) {
        expect(byFamily[family], hasLength(1), reason: family);
        final font = byFamily[family]!.single as Map<String, dynamic>;
        expect(
          Uri.decodeFull(font['asset'] as String),
          face.asset,
          reason: family,
        );
        expect(font['style'], isNot('italic'), reason: family);
      }
    },
  );

  test('both faces load into the Flutter font collection', () async {
    for (final MapEntry(key: family, value: face) in _fontFamilies.entries) {
      final loader = FontLoader(family)..addFont(rootBundle.load(face.asset));
      await loader.load();
    }
  });

  test(
    'both OFL 1.1 notices are bundled assets with their copyright',
    () async {
      for (final path in _noticeAssets) {
        final notice = await rootBundle.loadString(path);
        expect(notice, contains('SIL Open Font License, Version 1.1'));
      }
      final bodoni = await rootBundle.loadString(
        'assets/fonts/bodonimoda/OFL.txt',
      );
      expect(
        bodoni,
        contains(
          'Copyright 2020 The Bodoni Moda Project Authors '
          '(https://github.com/indestructible-type/Bodoni)',
        ),
      );
      final inter = await rootBundle.loadString('assets/fonts/inter/OFL.txt');
      expect(
        inter,
        contains(
          'Copyright 2020 The Inter Project Authors '
          '(https://github.com/rsms/inter)',
        ),
      );
    },
  );

  test('existing catalog asset remains bundled and loadable', () async {
    final catalog = await rootBundle.loadString('assets/syllabus_catalog.json');
    final decoded = jsonDecode(catalog) as Map<String, dynamic>;

    expect(catalog, isNotEmpty);
    expect(decoded['sections'], hasLength(5));
  });
}
