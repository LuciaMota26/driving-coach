import 'topic_detail.dart';

enum ConceptState { unseen, learning, mastered }

typedef ConceptKey = ({int topicId, String conceptId});

class ConceptAssessment {
  const ConceptAssessment(this.state, this.assessedAt);

  final ConceptState state;
  final DateTime assessedAt;
}

typedef ProgressSnapshot = Map<ConceptKey, ConceptAssessment>;

bool isValidConceptKey(ConceptKey key) =>
    key.topicId > 0 && RegExp(r'^[a-z0-9][a-z0-9-]*$').hasMatch(key.conceptId);

class MasterySummary {
  const MasterySummary({
    required this.unseen,
    required this.learning,
    required this.mastered,
  });

  final int unseen;
  final int learning;
  final int mastered;

  int get total => unseen + learning + mastered;
  double get fraction => total == 0 ? 0 : mastered / total;
}

Set<ConceptKey> conceptKeys(TopicDetail detail) => {
  for (final section in detail.sections)
    for (final concept in section.concepts)
      (topicId: detail.topicId, conceptId: concept.id),
};

MasterySummary summarizeMastery(
  Iterable<ConceptKey> keys,
  ProgressSnapshot snapshot,
) {
  var unseen = 0;
  var learning = 0;
  var mastered = 0;
  for (final key in keys.toSet()) {
    switch (snapshot[key]?.state ?? ConceptState.unseen) {
      case ConceptState.unseen:
        unseen++;
      case ConceptState.learning:
        learning++;
      case ConceptState.mastered:
        mastered++;
    }
  }
  return MasterySummary(unseen: unseen, learning: learning, mastered: mastered);
}

/// Stores keys only; an omitted topic means its content could not be loaded.
class ConceptInventory {
  ConceptInventory(Map<int, Set<ConceptKey>> topics)
    : topics = Map.unmodifiable({
        for (final entry in topics.entries)
          entry.key: Set<ConceptKey>.unmodifiable(entry.value),
      });

  final Map<int, Set<ConceptKey>> topics;

  bool get isComplete => availableTopicIds.every(topics.containsKey);

  MasterySummary? forTopic(int topicId, ProgressSnapshot snapshot) {
    final keys = topics[topicId];
    return keys == null ? null : summarizeMastery(keys, snapshot);
  }

  MasterySummary? overall(ProgressSnapshot snapshot) => isComplete
      ? summarizeMastery(
          availableTopicIds.expand((id) => topics[id]!),
          snapshot,
        )
      : null;
}

Future<ConceptInventory> loadConceptInventory({
  Future<String> Function(int topicId)? readTopic,
}) async {
  final reader = readTopic ?? (id) => readTopicDetailAsset(topicId: id);
  final entries = await Future.wait(
    availableTopicIds.map((id) async {
      try {
        final detail = await loadTopicDetail(
          () => reader(id),
          expectedTopicId: id,
        );
        return MapEntry(id, conceptKeys(detail));
      } catch (_) {
        // Other topics remain usable even if one packaged asset is defective.
        return null;
      }
    }),
  );
  return ConceptInventory({
    for (final entry in entries)
      if (entry != null) entry.key: entry.value,
  });
}
