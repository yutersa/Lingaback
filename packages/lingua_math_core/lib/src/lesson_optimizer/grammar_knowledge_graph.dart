final class GrammarKnowledgeGraph([Map<String, Set<String>>? adjacency]) {
  factory defaultCurriculum() => GrammarKnowledgeGraph()
    ..addTopic('present_simple')
    ..addTopic('adverbs_of_frequency', prerequisites: ['present_simple'])
    ..addTopic('present_continuous', prerequisites: ['present_simple'])
    ..addTopic('past_simple', prerequisites: ['present_simple'])
    ..addTopic(
      'past_continuous',
      prerequisites: ['past_simple', 'present_continuous'],
    )
    ..addTopic(
      'present_perfect',
      prerequisites: ['past_simple', 'present_simple'],
    )
    ..addTopic(
      'past_perfect',
      prerequisites: ['past_simple', 'present_perfect'],
    )
    ..addTopic('conditionals_first', prerequisites: ['present_simple'])
    ..addTopic(
      'conditionals_second',
      prerequisites: ['past_simple', 'conditionals_first'],
    )
    ..addTopic(
      'passive_voice',
      prerequisites: ['past_simple', 'present_perfect'],
    );

  final Map<String, Set<String>> _prerequisites = adjacency != null
      ? adjacency.map((k, v) => MapEntry(k, Set<String>.from(v)))
      : <String, Set<String>>{};

  void addTopic(String topicId, {List<String> prerequisites = const []}) {
    _prerequisites.putIfAbsent(topicId, () => <String>{}).addAll(prerequisites);
    for (final prereq in prerequisites) {
      _prerequisites.putIfAbsent(prereq, () => <String>{});
    }
  }

  Set<String> getImmediatePrerequisites(String topicId) =>
      Set<String>.unmodifiable(_prerequisites[topicId] ?? const <String>{});

  Set<String> getAllAncestors(String topicId) {
    final result = <String>{};
    final queue = <String>[...?_prerequisites[topicId]];

    while (queue.isNotEmpty) {
      final current = queue.removeAt(0);
      if (result.add(current)) {
        final parents = _prerequisites[current];
        if (parents != null) {
          queue.addAll(parents);
        }
      }
    }
    return result;
  }

  List<String> findWeakPrerequisites(
    String topicId,
    Map<String, double> topicMastery, {
    double masteryThreshold = 0.75,
  }) {
    final ancestors = getAllAncestors(topicId);
    final weak = <String>[];

    for (final ancestor in ancestors) {
      final mastery = topicMastery[ancestor] ?? 0.0;
      if (mastery < masteryThreshold) {
        weak.add(ancestor);
      }
    }

    return weak;
  }
}
