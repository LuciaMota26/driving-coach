import 'dart:convert';

import 'package:flutter/services.dart';

const syllabusCatalogAssetPath = 'assets/syllabus_catalog.json';

const _sectionIdRanges = <(int, int)>[
  (1, 8),
  (9, 15),
  (16, 22),
  (23, 29),
  (30, 38),
];

class SyllabusTopic {
  const SyllabusTopic({required this.id, required this.title});

  final int id;
  final String title;
}

class SyllabusSection {
  SyllabusSection({
    required this.label,
    required this.heading,
    required List<SyllabusTopic> topics,
  }) : topics = List.unmodifiable(topics);

  final String label;
  final String heading;
  final List<SyllabusTopic> topics;
}

Future<String> readSyllabusCatalogAsset({AssetBundle? bundle}) {
  return (bundle ?? rootBundle).loadString(syllabusCatalogAssetPath);
}

Future<List<SyllabusSection>> loadSyllabusCatalog(
  Future<String> Function() readAsset,
) async {
  final text = await readAsset();
  final decoded = jsonDecode(text);

  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Catalog root must be a JSON object.');
  }

  final sectionsValue = decoded['sections'];
  if (sectionsValue is! List) {
    throw const FormatException('Catalog sections must be a list.');
  }

  if (sectionsValue.length != _sectionIdRanges.length) {
    throw const FormatException('Catalog must contain exactly five sections.');
  }

  final sections = <SyllabusSection>[];
  for (
    var sectionIndex = 0;
    sectionIndex < sectionsValue.length;
    sectionIndex++
  ) {
    final sectionValue = sectionsValue[sectionIndex];
    if (sectionValue is! Map<String, dynamic>) {
      throw FormatException('Section $sectionIndex must be a JSON object.');
    }

    final label = _requireNonBlankString(sectionValue, 'label', sectionIndex);
    final heading = _requireNonBlankString(
      sectionValue,
      'heading',
      sectionIndex,
    );

    final topicsValue = sectionValue['topics'];
    if (topicsValue is! List) {
      throw FormatException('Section $sectionIndex topics must be a list.');
    }

    final (startId, endId) = _sectionIdRanges[sectionIndex];
    final expectedCount = endId - startId + 1;
    if (topicsValue.length != expectedCount) {
      throw FormatException(
        'Section $sectionIndex must contain $expectedCount topics.',
      );
    }

    final topics = <SyllabusTopic>[];
    for (var topicIndex = 0; topicIndex < topicsValue.length; topicIndex++) {
      final topicValue = topicsValue[topicIndex];
      if (topicValue is! Map<String, dynamic>) {
        throw FormatException(
          'Topic $topicIndex in section $sectionIndex must be a JSON object.',
        );
      }

      final id = topicValue['id'];
      if (id is! int) {
        throw FormatException(
          'Topic $topicIndex in section $sectionIndex must have an integer id.',
        );
      }

      final expectedId = startId + topicIndex;
      if (id != expectedId) {
        throw FormatException(
          'Topic $topicIndex in section $sectionIndex must have id $expectedId.',
        );
      }

      final title = _requireNonBlankString(
        topicValue,
        'title',
        sectionIndex,
        topicIndex: topicIndex,
      );
      topics.add(SyllabusTopic(id: id, title: title));
    }

    sections.add(
      SyllabusSection(label: label, heading: heading, topics: topics),
    );
  }

  return List.unmodifiable(sections);
}

String _requireNonBlankString(
  Map<String, dynamic> value,
  String key,
  int sectionIndex, {
  int? topicIndex,
}) {
  final field = value[key];
  if (field is! String || field.trim().isEmpty) {
    final location = topicIndex == null
        ? 'Section $sectionIndex'
        : 'Topic $topicIndex in section $sectionIndex';
    throw FormatException('$location must have a non-blank string $key.');
  }
  return field;
}
