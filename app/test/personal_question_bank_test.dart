import 'dart:convert';
import 'dart:typed_data';

import 'package:driving_coach/question_bank.dart';
import 'package:driving_coach/study_resources.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _PrivateBundle extends CachingAssetBundle {
  _PrivateBundle(this.files);
  final Map<String, List<int>> files;

  @override
  Future<ByteData> load(String key) async {
    final bytes = files[key];
    if (bytes == null) throw StateError('Missing synthetic asset');
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late StudyResources resources;
  late StudyQuestion baseQuestion;
  late Map<String, dynamic> row;

  setUpAll(() async {
    resources = await loadStudyResources();
    baseQuestion = resources.originalBank.questions.first;
    row = {
      'id': 'personal-123456',
      'topicId': baseQuestion.concept.topicId,
      'conceptId': baseQuestion.concept.conceptId,
      'format': 'singleChoice',
      'difficulty': 'intermediate',
      'prompt': 'Pregunta privada sintética para comprobar carga',
      'items': [
        {'id': 'a', 'text': 'Opción A'},
        {'id': 'b', 'text': 'Opción B'},
        {'id': 'c', 'text': 'Opción C'},
      ],
      'answer': ['b'],
      'examStyle': true,
      'explanation': 'Explicación sintética',
      'sourceId': baseQuestion.sourceId,
      'sourceUrl': baseQuestion.sourceUrl,
      'reviewDate': '2026-12-30',
      'origin': {'deck': 'Mazo sintético::Tests', 'noteId': '123456'},
    };
  });

  String document(List<Map<String, dynamic>> rows) =>
      jsonEncode({'version': 1, 'questions': rows});

  Future<QuestionBank> load(
    String? text, {
    Set<String> images = const {},
    Map<String, List<int>> imageBytes = const {},
  }) => loadOptionalPersonalBank(
    resources.originalBank,
    topics: resources.topics,
    availableAssets: {if (text != null) personalBankAssetPath, ...images},
    bundle: _PrivateBundle({
      if (text != null) personalBankAssetPath: utf8.encode(text),
      ...imageBytes,
    }),
  );

  test('bundled personal bank is loaded when present', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    if (!manifest.listAssets().contains(personalBankAssetPath)) {
      expect(resources.bank, same(resources.originalBank));
      return;
    }
    final raw = jsonDecode(await rootBundle.loadString(personalBankAssetPath))
        as Map<String, dynamic>;
    final rows = raw['questions'] as List;
    expect(resources.bank.questions.length,
        resources.originalBank.questions.length + rows.length);
    final imported = resources.bank.questions
        .where((q) => q.personalOrigin != null)
        .toList();
    expect(imported.length, rows.length);
    for (final question in imported) {
      expect(gradeAnswer(question, question.answer), isTrue);
    }
  });

  test('missing supplement retains original bank', () async {
    expect(await load(null), same(resources.originalBank));
  });

  test('valid supplement preserves original IDs and grading', () async {
    final merged = await load(document([row]));
    expect(merged.questions.length, resources.originalBank.questions.length + 1);
    expect(merged.byId[baseQuestion.id], same(baseQuestion));
    final imported = merged.byId['personal-123456']!;
    expect(imported.personalOrigin!.noteId, '123456');
    expect(imported.difficulty, QuestionDifficulty.intermediate);
    expect(imported.examStyle, isTrue);
    expect(gradeAnswer(imported, SelectionAnswer(['b'])), isTrue);
    expect(gradeAnswer(imported, SelectionAnswer(['a'])), isFalse);
  });

  test('a malformed supplement is rejected atomically', () async {
    final invalid = [
      '{',
      document([{...row, 'id': baseQuestion.id}]),
      document([{...row, 'prompt': baseQuestion.prompt}]),
      document([{...row, 'origin': null}]),
      document([{...row, 'answer': ['foreign']}]),
      document([{...row, 'sourceUrl': 'https://example.invalid'}]),
      document([{...row, 'difficulty': 'unknown'}]),
      document([row, {...row, 'id': 'personal-999'}]),
    ];
    for (final text in invalid) {
      expect(await load(text), same(resources.originalBank));
    }
  });

  test('unavailable or empty private image rejects supplement', () async {
    const image = 'assets/questions/personal-example.png';
    final visual = document([
      {...row, 'image': image, 'imageDescription': 'Imagen sintética'},
    ]);
    expect(await load(visual), same(resources.originalBank));
    expect(
      await load(visual, images: {image}),
      same(resources.originalBank),
    );
    expect(
      await load(visual, images: {image}, imageBytes: {image: []}),
      same(resources.originalBank),
    );
  });

  test('original decoder does not admit private origin or IDs', () {
    expect(
      () => decodeQuestionBank(document([row]), topics: resources.topics),
      throwsFormatException,
    );
  });
}
