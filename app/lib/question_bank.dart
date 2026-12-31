import 'dart:convert';

import 'learning_progress.dart';
import 'topic_detail.dart';

enum QuestionFormat { singleChoice, multipleSelect, matching, ordering }

/// Internal cognitive demand. Never displayed as a question label.
enum QuestionDifficulty { basic, intermediate, advanced }

bool validStudyId(String id) => RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(id);

class QuestionItem {
  const QuestionItem(this.id, this.text);
  final String id;
  final String text;
}

/// A selection or ordering is represented by IDs, never by display positions.
sealed class QuestionAnswer {
  const QuestionAnswer();
}

class SelectionAnswer extends QuestionAnswer {
  SelectionAnswer(Iterable<String> ids) : ids = List.unmodifiable(ids);
  final List<String> ids;
}

class MatchingAnswer extends QuestionAnswer {
  MatchingAnswer(Map<String, String> pairs) : pairs = Map.unmodifiable(pairs);
  final Map<String, String> pairs;
}

class OrderingAnswer extends QuestionAnswer {
  OrderingAnswer(Iterable<String> ids) : ids = List.unmodifiable(ids);
  final List<String> ids;
}

class StudyQuestion {
  StudyQuestion._({
    required this.id,
    required this.concept,
    required this.format,
    required this.difficulty,
    required this.prompt,
    required List<QuestionItem> items,
    required List<QuestionItem> targets,
    required this.answer,
    required this.examStyle,
    required this.explanation,
    required this.sourceId,
    required this.sourceUrl,
    required this.reviewDate,
    this.image,
    this.imageDescription,
    this.personalOrigin,
  }) : items = List.unmodifiable(items),
       targets = List.unmodifiable(targets);

  final String id;
  final ConceptKey concept;
  final QuestionFormat format;
  final QuestionDifficulty difficulty;
  final String prompt;
  final List<QuestionItem> items;
  final List<QuestionItem> targets;
  final QuestionAnswer answer;
  final bool examStyle;
  final String explanation;
  final String sourceId;
  final String sourceUrl;
  final String reviewDate;
  final String? image;
  final String? imageDescription;
  final PersonalQuestionOrigin? personalOrigin;
}

/// Private provenance, never used as assessment history or UI copy.
class PersonalQuestionOrigin {
  const PersonalQuestionOrigin(this.deck, this.noteId);
  final String deck;
  final String noteId;
}

class QuestionBank {
  QuestionBank._(List<StudyQuestion> questions)
    : questions = List.unmodifiable(questions),
      byId = Map.unmodifiable({for (final q in questions) q.id: q});

  final List<StudyQuestion> questions;
  final Map<String, StudyQuestion> byId;

  Set<ConceptKey> get coveredConcepts => {for (final q in questions) q.concept};

  List<StudyQuestion> forConcept(ConceptKey key) =>
      questions.where((q) => q.concept == key).toList(growable: false);
}

Map<String, dynamic> _object(Object? value, String field) {
  if (value is! Map<String, dynamic>) throw FormatException('Invalid $field.');
  return value;
}

String _text(Object? value, String field) {
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Invalid $field.');
  }
  return value;
}

String _id(Object? value, String field) {
  final id = _text(value, field);
  if (!validStudyId(id)) throw FormatException('Invalid $field.');
  return id;
}

List<QuestionItem> _items(Object? value, String field) {
  if (value is! List || value.length < 2) {
    throw FormatException('Invalid $field.');
  }
  final seen = <String>{};
  final items = <QuestionItem>[];
  for (final entry in value) {
    final item = _object(entry, field);
    final id = _id(item['id'], '$field ID');
    if (!seen.add(id)) throw FormatException('Duplicate $field ID.');
    items.add(QuestionItem(id, _text(item['text'], '$field text')));
  }
  return items;
}

List<String> _ids(Object? value) {
  if (value is! List) throw const FormatException('Invalid answer.');
  return [for (final id in value) _id(id, 'answer ID')];
}

bool _sameSet(Iterable<String> a, Iterable<String> b) {
  final first = a.toSet();
  final second = b.toSet();
  return first.length == second.length && first.containsAll(second);
}

bool _sameOrder(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var index = 0; index < a.length; index++) {
    if (a[index] != b[index]) return false;
  }
  return true;
}

/// Reject incomplete, duplicate, foreign or mismatched response types before
/// grading. An unanswered question must not turn into a false result.
void _validateAnswer(
  QuestionFormat format,
  List<QuestionItem> items,
  List<QuestionItem> targets,
  QuestionAnswer answer,
) {
  final itemIds = items.map((item) => item.id).toSet();
  final targetIds = targets.map((item) => item.id).toSet();
  final valid = switch ((format, answer)) {
    (QuestionFormat.singleChoice, SelectionAnswer(:final ids)) =>
      ids.length == 1 && itemIds.contains(ids.single),
    (QuestionFormat.multipleSelect, SelectionAnswer(:final ids)) =>
      ids.isNotEmpty &&
          ids.toSet().length == ids.length &&
          itemIds.containsAll(ids),
    (QuestionFormat.matching, MatchingAnswer(:final pairs)) =>
      itemIds.length == targetIds.length &&
          pairs.length == itemIds.length &&
          _sameSet(pairs.keys, itemIds) &&
          _sameSet(pairs.values, targetIds),
    (QuestionFormat.ordering, OrderingAnswer(:final ids)) =>
      ids.length == itemIds.length && _sameSet(ids, itemIds),
    _ => false,
  };
  if (!valid) throw const FormatException('Incomplete or invalid response.');
}

/// Exact-set, exact-mapping or exact-order grading; no subjective scoring.
bool gradeAnswer(StudyQuestion question, QuestionAnswer response) {
  _validateAnswer(question.format, question.items, question.targets, response);
  return switch ((question.answer, response)) {
    (
      SelectionAnswer(ids: final expected),
      SelectionAnswer(ids: final actual),
    ) =>
      _sameSet(expected, actual),
    (
      MatchingAnswer(pairs: final expected),
      MatchingAnswer(pairs: final actual),
    ) =>
      expected.entries.every((entry) => actual[entry.key] == entry.value),
    (OrderingAnswer(ids: final expected), OrderingAnswer(ids: final actual)) =>
      _sameOrder(expected, actual),
    _ => throw const FormatException('Invalid response type.'),
  };
}

/// Validate the entire document against already validated topic content and
/// the bundled asset manifest. Bank coverage is measured, not hardcoded here.
QuestionBank decodeQuestionBank(
  String text, {
  required Map<int, TopicDetail> topics,
  Set<String> availableImages = const {},
  bool personal = false,
}) {
  final root = _object(jsonDecode(text), 'question bank');
  if (root['version'] is! int ||
      root['version'] != 1 ||
      root['questions'] is! List ||
      (root['questions'] as List).isEmpty) {
    throw const FormatException('Invalid question bank.');
  }
  final questions = <StudyQuestion>[];
  final seen = <String>{};
  final prompts = <String>{};
  for (final entry in root['questions'] as List) {
    final q = _object(entry, 'question');
    final id = _id(q['id'], 'question ID');
    if (!seen.add(id)) throw const FormatException('Duplicate question ID.');
    PersonalQuestionOrigin? origin;
    if (personal) {
      if (!id.startsWith('personal-')) {
        throw const FormatException('Invalid personal question ID.');
      }
      final data = _object(q['origin'], 'personal origin');
      final deck = _text(data['deck'], 'origin deck');
      final noteId = _text(data['noteId'], 'origin note ID');
      if (!RegExp(r'^\d+$').hasMatch(noteId)) {
        throw const FormatException('Invalid personal note ID.');
      }
      origin = PersonalQuestionOrigin(deck, noteId);
    } else if (id.startsWith('personal-') || q.containsKey('origin')) {
      throw const FormatException('Personal question in original bank.');
    }

    final topicId = q['topicId'];
    if (topicId is! int || !topics.containsKey(topicId)) {
      throw const FormatException('Unknown question topic.');
    }
    final topic = topics[topicId]!;
    final conceptId = _id(q['conceptId'], 'concept ID');
    final concepts = topic.sections
        .expand((s) => s.concepts)
        .where((c) => c.id == conceptId);
    if (topic.topicId != topicId || concepts.length != 1) {
      throw const FormatException('Unknown question concept.');
    }
    final format = QuestionFormat.values
        .where((f) => f.name == q['format'])
        .firstOrNull;
    if (format == null ||
        q['examStyle'] is! bool ||
        (q['examStyle'] == true && format != QuestionFormat.singleChoice)) {
      throw const FormatException(
        'Invalid question format or simulation eligibility.',
      );
    }
    final difficulty = QuestionDifficulty.values
        .where((d) => d.name == q['difficulty'])
        .firstOrNull;
    if (difficulty == null) {
      throw const FormatException('Invalid question difficulty.');
    }
    final prompt = _text(q['prompt'], 'prompt');
    if (!prompts.add(
      prompt.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' '),
    )) {
      throw const FormatException('Duplicate question prompt.');
    }
    final items = _items(q['items'], 'items');
    if (personal &&
        items.map((item) => _normalizedPrompt(item.text)).toSet().length !=
            items.length) {
      throw const FormatException('Duplicate personal answer choices.');
    }

    if (q['examStyle'] == true && items.length != 3) {
      throw const FormatException(
        'Exam-style question requires three choices.',
      );
    }
    final targets = format == QuestionFormat.matching
        ? _items(q['targets'], 'targets')
        : <QuestionItem>[];
    if (format != QuestionFormat.matching && q.containsKey('targets')) {
      throw const FormatException('Unexpected matching targets.');
    }
    final answer = switch (format) {
      QuestionFormat.singleChoice ||
      QuestionFormat.multipleSelect => SelectionAnswer(_ids(q['answer'])),
      QuestionFormat.ordering => OrderingAnswer(_ids(q['answer'])),
      QuestionFormat.matching => MatchingAnswer({
        for (final pair in _object(q['answer'], 'matching answer').entries)
          _id(pair.key, 'matching item ID'): _id(
            pair.value,
            'matching target ID',
          ),
      }),
    };
    _validateAnswer(format, items, targets, answer);
    // At least one incorrect alternative is needed in select-all questions.
    if (format == QuestionFormat.multipleSelect &&
        (answer as SelectionAnswer).ids.length == items.length) {
      throw const FormatException('Multiple-select answer has no distractor.');
    }
    final sourceId = _id(q['sourceId'], 'source ID');
    final sourceUrl = _text(q['sourceUrl'], 'source URL');
    if (!concepts.single.sourceIds.contains(sourceId) ||
        !topic.sources.any((s) => s.id == sourceId && s.url == sourceUrl)) {
      throw const FormatException(
        'Question source is not linked to the concept.',
      );
    }
    final reviewDate = _text(q['reviewDate'], 'review date');
    final date = DateTime.tryParse(reviewDate);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(reviewDate) ||
        date == null ||
        date.toIso8601String().substring(0, 10) != reviewDate) {
      throw const FormatException('Invalid review date.');
    }
    String? image;
    String? description;
    if (q.containsKey('image') || q.containsKey('imageDescription')) {
      image = _text(q['image'], 'illustration');
      description = _text(q['imageDescription'], 'illustration description');
      if (!availableImages.contains(image)) {
        throw const FormatException('Unknown question illustration.');
      }
    }
    questions.add(
      StudyQuestion._(
        id: id,
        concept: (topicId: topicId, conceptId: conceptId),
        format: format,
        difficulty: difficulty,
        prompt: prompt,
        items: items,
        targets: targets,
        answer: answer,
        examStyle: q['examStyle'] as bool,
        explanation: _text(q['explanation'], 'explanation'),
        sourceId: sourceId,
        sourceUrl: sourceUrl,
        reviewDate: reviewDate,
        image: image,
        imageDescription: description,
        personalOrigin: origin,
      ),
    );
  }
  return QuestionBank._(questions);
}

String _normalizedPrompt(String text) =>
    text.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

/// Merge only an entirely valid private supplement. Never replace original IDs
/// or prompts; the caller can retain the original bank if this throws.
QuestionBank mergePersonalQuestionBank(
  QuestionBank original,
  String text, {
  required Map<int, TopicDetail> topics,
  required Set<String> availableImages,
}) {
  final supplement = decodeQuestionBank(
    text,
    topics: topics,
    availableImages: availableImages,
    personal: true,
  );
  final ids = original.byId.keys.toSet();
  final prompts = original.questions
      .map((q) => _normalizedPrompt(q.prompt))
      .toSet();
  for (final question in supplement.questions) {
    if (!ids.add(question.id) ||
        !prompts.add(_normalizedPrompt(question.prompt))) {
      throw const FormatException('Duplicate question across banks.');
    }
    final image = question.image;
    if (image != null &&
        !RegExp(r'^assets/questions/personal-[a-z0-9-]+\.png$')
            .hasMatch(image)) {
      throw const FormatException('Invalid personal illustration path.');
    }
  }
  return QuestionBank._([...original.questions, ...supplement.questions]);
}
