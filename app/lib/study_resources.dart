import 'package:flutter/services.dart';

import 'learning_progress.dart';
import 'question_bank.dart';
import 'syllabus_catalog.dart';
import 'topic_detail.dart';

const questionBankAssetPath = 'assets/questions/question_bank.json';
const personalBankAssetPath = 'assets/questions/personal_bank.json';

class StudyResources {
  StudyResources._(
    Map<int, TopicDetail> topics,
    this.bank,
    this.originalBank,
    Map<int, String> titles,
  ) : topics = Map.unmodifiable(topics),
      titles = Map.unmodifiable(titles);

  final Map<int, TopicDetail> topics;
  final QuestionBank bank;
  final QuestionBank originalBank;
  final Map<int, String> titles;

  int get conceptCount => topics.values
      .expand((topic) => topic.sections)
      .fold(0, (total, section) => total + section.concepts.length);

  TopicConcept conceptFor(ConceptKey key) => topics[key.topicId]!.sections
      .expand((section) => section.concepts)
      .singleWhere((concept) => concept.id == key.conceptId);
}

/// One offline read boundary for the complete, validated study resources.
Future<StudyResources> loadStudyResources({AssetBundle? bundle}) async {
  final assets = bundle ?? rootBundle;
  final manifest = await AssetManifest.loadFromAssetBundle(assets);
  final catalog = await loadSyllabusCatalog(
    () => readSyllabusCatalogAsset(bundle: assets),
  );
  final topics = <int, TopicDetail>{
    for (final id in availableTopicIds)
      id: await loadTopicDetail(
        () => readTopicDetailAsset(topicId: id, bundle: assets),
        expectedTopicId: id,
      ),
  };
  final availableImages = manifest.listAssets().toSet();
  final original = decodeQuestionBank(
    await assets.loadString(questionBankAssetPath),
    topics: topics,
    availableImages: availableImages,
  );
  final bank = await loadOptionalPersonalBank(
    original,
    topics: topics,
    availableAssets: availableImages,
    bundle: assets,
  );
  return StudyResources._(topics, bank, original, {
    for (final section in catalog)
      for (final topic in section.topics) topic.id: topic.title,
  });
}

/// Private supplement failure must never prevent access to the original coach.
Future<QuestionBank> loadOptionalPersonalBank(
  QuestionBank original, {
  required Map<int, TopicDetail> topics,
  required Set<String> availableAssets,
  required AssetBundle bundle,
}) async {
  if (!availableAssets.contains(personalBankAssetPath)) return original;
  try {
    final merged = mergePersonalQuestionBank(
      original,
      await bundle.loadString(personalBankAssetPath),
      topics: topics,
      availableImages: availableAssets,
    );
    final images = merged.questions
        .where((q) => q.personalOrigin != null && q.image != null)
        .map((q) => q.image!)
        .toSet();
    for (final image in images) {
      if ((await bundle.load(image)).lengthInBytes == 0) return original;
    }
    return merged;
  } catch (_) {
    // Includes missing or unreadable optional assets and invalid private JSON.
    // The independently validated original bank is still available.
    return original;
  }
}
