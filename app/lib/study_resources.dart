import 'package:flutter/services.dart';

import 'learning_progress.dart';
import 'question_bank.dart';
import 'syllabus_catalog.dart';
import 'topic_detail.dart';

const questionBankAssetPath = 'assets/questions/question_bank.json';

class StudyResources {
  StudyResources._(
    Map<int, TopicDetail> topics,
    this.bank,
    Map<int, String> titles,
  ) : topics = Map.unmodifiable(topics),
      titles = Map.unmodifiable(titles);

  final Map<int, TopicDetail> topics;
  final QuestionBank bank;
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
  final bank = decodeQuestionBank(
    await assets.loadString(questionBankAssetPath),
    topics: topics,
    availableImages: manifest.listAssets().toSet(),
  );
  return StudyResources._(topics, bank, {
    for (final section in catalog)
      for (final topic in section.topics) topic.id: topic.title,
  });
}
