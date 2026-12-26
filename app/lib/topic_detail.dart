import 'dart:convert';

import 'package:flutter/services.dart';

const int topicDetailTopicId = 1;
const String topicDetailAssetPath = 'assets/topic_1.json';

class TopicDetail {
  TopicDetail({
    required this.topicId,
    required List<TopicDetailSection> sections,
    required this.source,
  }) : sections = List.unmodifiable(sections);

  final int topicId;
  final List<TopicDetailSection> sections;
  final TopicDetailSource source;
}

class TopicDetailSection {
  const TopicDetailSection({
    required this.id,
    required this.heading,
    required this.body,
  });

  final String id;
  final String heading;
  final String body;
}

class TopicDetailSource {
  const TopicDetailSource({
    required this.citation,
    required this.url,
    required this.editionDate,
    required this.reviewDate,
  });

  final String citation;
  final String url;
  final String editionDate;
  final String reviewDate;
}

Future<String> readTopicDetailAsset({AssetBundle? bundle}) {
  return (bundle ?? rootBundle).loadString(topicDetailAssetPath);
}

Future<TopicDetail> loadTopicDetail(
  Future<String> Function() readAsset, {
  int expectedTopicId = topicDetailTopicId,
}) async {
  if (expectedTopicId != topicDetailTopicId) {
    throw FormatException('Unsupported topic ID $expectedTopicId.');
  }

  final text = await readAsset();
  final decoded = jsonDecode(text);
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Topic detail root must be a JSON object.');
  }

  final topicId = decoded['topicId'];
  if (topicId is! int) {
    throw const FormatException('Topic detail must have an integer topicId.');
  }
  if (topicId != expectedTopicId) {
    throw FormatException(
      'Topic detail topicId $topicId does not match requested ID '
      '$expectedTopicId.',
    );
  }

  final sectionsValue = decoded['sections'];
  if (sectionsValue is! List) {
    throw const FormatException('Topic detail sections must be a list.');
  }
  if (sectionsValue.length != 2) {
    throw const FormatException(
      'Topic detail must contain exactly two sections.',
    );
  }

  final sections = <TopicDetailSection>[];
  final sectionIds = <String>{};
  for (var index = 0; index < sectionsValue.length; index++) {
    final sectionValue = sectionsValue[index];
    final location = 'Section $index';
    if (sectionValue is! Map<String, dynamic>) {
      throw FormatException('$location must be a JSON object.');
    }
    final id = _requireNonBlankString(sectionValue, 'id', location);
    if (!sectionIds.add(id)) {
      throw FormatException('$location has duplicate id "$id".');
    }
    final heading = _requireNonBlankString(sectionValue, 'heading', location);
    final body = _requireNonBlankString(sectionValue, 'body', location);
    sections.add(TopicDetailSection(id: id, heading: heading, body: body));
  }

  final sourceValue = decoded['source'];
  if (sourceValue is! Map<String, dynamic>) {
    throw const FormatException('Topic detail source must be a JSON object.');
  }
  final citation = _requireNonBlankString(sourceValue, 'citation', 'Source');
  final url = _requireNonBlankString(sourceValue, 'url', 'Source');
  final uri = Uri.tryParse(url);
  if (uri == null ||
      !uri.hasScheme ||
      uri.scheme != 'https' ||
      !uri.hasAuthority ||
      uri.host.isEmpty ||
      uri.fragment.isEmpty) {
    throw const FormatException(
      'Source url must be an absolute https URL with a fragment.',
    );
  }
  final editionDate = _requireIsoDate(sourceValue, 'editionDate');
  final reviewDate = _requireIsoDate(sourceValue, 'reviewDate');

  return TopicDetail(
    topicId: topicId,
    sections: sections,
    source: TopicDetailSource(
      citation: citation,
      url: url,
      editionDate: editionDate,
      reviewDate: reviewDate,
    ),
  );
}

String _requireNonBlankString(
  Map<String, dynamic> value,
  String key,
  String location,
) {
  final field = value[key];
  if (field is! String || field.trim().isEmpty) {
    throw FormatException('$location must have a non-blank string $key.');
  }
  return field;
}

String _requireIsoDate(Map<String, dynamic> value, String key) {
  final field = _requireNonBlankString(value, key, 'Source');
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(field);
  if (match == null) {
    throw FormatException('Source $key must use ISO YYYY-MM-DD format.');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final parsed = DateTime.utc(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    throw FormatException('Source $key is not a valid calendar date.');
  }
  return field;
}
