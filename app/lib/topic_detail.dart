import 'dart:convert';

import 'package:flutter/services.dart';

/// Content is published incrementally; expand this set with verified lessons.
const Set<int> availableTopicIds = {
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  11,
  12,
  13,
  14,
  15,
  16,
  17,
  18,
  19,
  20,
  21,
  22,
  23,
  24,
  25,
  26,
  27,
  28,
  29,
  30,
  31,
  32,
  33,
  34,
  35,
  36,
  37,
  38,
};

String topicDetailAssetPath(int topicId) => 'assets/topics/$topicId.json';

class TopicDetail {
  TopicDetail({
    required this.topicId,
    required this.overview,
    required List<String> overviewSourceIds,
    List<LearningBlock> overviewBlocks = const [],
    required List<TopicDetailSection> sections,
    required List<TopicDetailSource> sources,
  }) : overviewSourceIds = List.unmodifiable(overviewSourceIds),
       overviewBlocks = List.unmodifiable(overviewBlocks),
       sections = List.unmodifiable(sections),
       sources = List.unmodifiable(sources);

  final int topicId;
  final String overview;
  final List<String> overviewSourceIds;
  final List<LearningBlock> overviewBlocks;
  final List<TopicDetailSection> sections;
  final List<TopicDetailSource> sources;
}

class TopicDetailSection {
  TopicDetailSection({
    required this.id,
    required this.heading,
    required List<TopicConcept> concepts,
  }) : concepts = List.unmodifiable(concepts);

  final String id;
  final String heading;
  final List<TopicConcept> concepts;
}

class TopicConcept {
  TopicConcept({
    required this.id,
    required this.heading,
    required List<String> sourceIds,
    required List<LearningBlock> blocks,
  }) : sourceIds = List.unmodifiable(sourceIds),
       blocks = List.unmodifiable(blocks);

  final String id;
  final String heading;
  final List<String> sourceIds;
  final List<LearningBlock> blocks;
}

enum LearningBlockType { text, points, example, note, table, diagram }

class DiagramLabel {
  const DiagramLabel(this.label, this.explanation);
  final String label;
  final String explanation;
}

class LearningBlock {
  LearningBlock({
    required this.type,
    this.text,
    this.title,
    this.image,
    this.description,
    List<String> items = const [],
    List<String> columns = const [],
    List<List<String>> rows = const [],
    List<DiagramLabel> labels = const [],
  }) : items = List.unmodifiable(items),
       columns = List.unmodifiable(columns),
       rows = List.unmodifiable(
         rows.map((row) => List<String>.unmodifiable(row)),
       ),
       labels = List.unmodifiable(labels);

  final LearningBlockType type;
  final String? text;
  final String? title;
  final String? image;
  final String? description;
  final List<String> items;
  final List<String> columns;
  final List<List<String>> rows;
  final List<DiagramLabel> labels;
}

class TopicDetailSource {
  const TopicDetailSource({
    required this.id,
    required this.citation,
    required this.url,
    this.editionDate,
    required this.reviewDate,
  });

  final String id;
  final String citation;
  final String url;
  final String? editionDate;
  final String reviewDate;
}

Future<String> readTopicDetailAsset({int topicId = 1, AssetBundle? bundle}) {
  return (bundle ?? rootBundle).loadString(topicDetailAssetPath(topicId));
}

Future<TopicDetail> loadTopicDetail(
  Future<String> Function() readAsset, {
  required int expectedTopicId,
}) async {
  if (expectedTopicId < 1 || expectedTopicId > 38) {
    throw const FormatException('Unsupported topic ID.');
  }
  final root = _object(jsonDecode(await readAsset()), 'Topic');
  if (root['topicId'] is! int || root['topicId'] != expectedTopicId) {
    throw const FormatException('Topic ID does not match request.');
  }
  final sources = <TopicDetailSource>[];
  final sourceIds = <String>{};
  for (final entry in _list(root['sources'], 'Sources')) {
    final source = _object(entry, 'Source');
    final id = _id(source, sourceIds, 'Source');
    final url = _text(source['url'], 'Source URL');
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw const FormatException('Invalid source URL.');
    }
    sources.add(
      TopicDetailSource(
        id: id,
        citation: _text(source['citation'], 'Source citation'),
        url: url,
        editionDate: source['editionDate'] == null
            ? null
            : _date(source['editionDate'], 'Edition date'),
        reviewDate: _date(source['reviewDate'], 'Review date'),
      ),
    );
  }
  List<String> refs(Object? value) {
    final ids = _strings(value, 'Source references');
    if (ids.toSet().length != ids.length || !sourceIds.containsAll(ids)) {
      throw const FormatException('Unknown or duplicate source reference.');
    }
    return ids;
  }

  final sectionIds = <String>{};
  final conceptIds = <String>{};
  final sections = <TopicDetailSection>[];
  for (final entry in _list(root['sections'], 'Sections')) {
    final section = _object(entry, 'Section');
    final id = _id(section, sectionIds, 'Section');
    final concepts = <TopicConcept>[];
    for (final item in _list(section['concepts'], 'Concepts')) {
      final concept = _object(item, 'Concept');
      concepts.add(
        TopicConcept(
          id: _id(concept, conceptIds, 'Concept'),
          heading: _text(concept['heading'], 'Concept heading'),
          sourceIds: refs(concept['sourceIds']),
          blocks: _list(concept['blocks'], 'Blocks').map(_block).toList(),
        ),
      );
    }
    sections.add(
      TopicDetailSection(
        id: id,
        heading: _text(section['heading'], 'Section heading'),
        concepts: concepts,
      ),
    );
  }
  final overview = _object(root['overview'], 'Overview');
  return TopicDetail(
    topicId: expectedTopicId,
    overview: _text(overview['summary'], 'Overview summary'),
    overviewSourceIds: refs(overview['sourceIds']),
    overviewBlocks: overview['blocks'] == null
        ? const []
        : _list(overview['blocks'], 'Overview blocks').map(_block).toList(),
    sections: sections,
    sources: sources,
  );
}

LearningBlock _block(Object? value) {
  final block = _object(value, 'Block');
  switch (block['type']) {
    case 'text':
      return LearningBlock(
        type: LearningBlockType.text,
        text: _text(block['text'], 'Text block'),
      );
    case 'points':
      return LearningBlock(
        type: LearningBlockType.points,
        title: _text(block['title'], 'Points title'),
        items: _strings(block['items'], 'Points'),
      );
    case 'example':
    case 'note':
      return LearningBlock(
        type: block['type'] == 'example'
            ? LearningBlockType.example
            : LearningBlockType.note,
        title: _text(block['title'], 'Callout title'),
        text: _text(block['text'], 'Callout text'),
      );
    case 'table':
      final columns = _strings(block['columns'], 'Table columns');
      if (columns.length < 2 || columns.toSet().length != columns.length) {
        throw const FormatException('Invalid table columns.');
      }
      final rows = _list(block['rows'], 'Table rows').map((row) {
        final cells = _strings(row, 'Table row');
        if (cells.length != columns.length) {
          throw const FormatException('Table row length mismatch.');
        }
        return cells;
      }).toList();
      return LearningBlock(
        type: LearningBlockType.table,
        title: _text(block['title'], 'Table title'),
        columns: columns,
        rows: rows,
      );
    case 'diagram':
      final image = block['image'] == null
          ? null
          : _text(block['image'], 'Diagram image');
      if (image != null &&
          !RegExp(r'^assets/illustrations/[a-zA-Z0-9_-]+\.(png|webp|jpg)$')
              .hasMatch(image)) {
        throw const FormatException('Diagram must use a bundled illustration.');
      }
      final labels = <DiagramLabel>[];
      final seen = <String>{};
      if (block['labels'] != null) {
        for (final entry in _list(block['labels'], 'Diagram labels')) {
          final label = _object(entry, 'Diagram label');
          final name = _text(label['label'], 'Label');
          if (!seen.add(name)) {
            throw const FormatException('Duplicate diagram label.');
          }
          labels.add(
            DiagramLabel(
              name,
              _text(label['explanation'], 'Label explanation'),
            ),
          );
        }
      }
      if (image == null && labels.isEmpty) {
        throw const FormatException('Diagram requires image or labels.');
      }
      return LearningBlock(
        type: LearningBlockType.diagram,
        title: _text(block['title'], 'Diagram title'),
        image: image,
        description: _text(block['description'], 'Diagram description'),
        labels: labels,
      );
    default:
      throw const FormatException('Unknown learning block type.');
  }
}

Map<String, dynamic> _object(Object? value, String location) {
  if (value is! Map<String, dynamic>) {
    throw FormatException('$location must be an object.');
  }
  return value;
}

List<dynamic> _list(Object? value, String location) {
  if (value is! List || value.isEmpty) {
    throw FormatException('$location must be a non-empty list.');
  }
  return value;
}

String _text(Object? value, String location) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('$location must be non-blank text.');
  }
  return value.trim();
}

List<String> _strings(Object? value, String location) =>
    _list(value, location).map((item) => _text(item, location)).toList();

String _id(Map<String, dynamic> value, Set<String> seen, String location) {
  final id = _text(value['id'], '$location ID');
  if (!RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(id) || !seen.add(id)) {
    throw FormatException('Invalid or duplicate $location ID.');
  }
  return id;
}

String _date(Object? value, String location) {
  final date = _text(value, location);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
    throw FormatException('Invalid $location.');
  }
  final parsed = DateTime.tryParse(date);
  if (parsed == null || parsed.toIso8601String().substring(0, 10) != date) {
    throw FormatException('Invalid $location.');
  }
  return date;
}
