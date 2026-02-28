/// Public domain metadata for the six early-childhood development domains.
///
/// Used by SkillRadarChart, GameSummaryScreen, and related widgets to display
/// consistent information about each development domain.
class DomainMetadata {
  final String key;
  final String label;
  final String emoji;
  final String description;

  const DomainMetadata({
    required this.key,
    required this.label,
    required this.emoji,
    required this.description,
  });
}

/// All six development domains used in Jambat.
const List<DomainMetadata> allDomains = [
  DomainMetadata(
    key: 'language_literacy',
    label: 'Language & Literacy',
    emoji: '🔤',
    description: 'Recognising, reading and spelling words.',
  ),
  DomainMetadata(
    key: 'fine_motor',
    label: 'Fine Motor',
    emoji: '✍️',
    description: 'Tracing and pencil-control skills.',
  ),
  DomainMetadata(
    key: 'comprehension',
    label: 'Comprehension',
    emoji: '🧠',
    description: 'Understanding word meanings in context.',
  ),
  DomainMetadata(
    key: 'persistence',
    label: 'Persistence & Grit',
    emoji: '💪',
    description: 'Trying again after getting something wrong.',
  ),
  DomainMetadata(
    key: 'attention_span',
    label: 'Attention Span',
    emoji: '⏱️',
    description: 'Staying focused and working at a steady pace.',
  ),
  DomainMetadata(
    key: 'learning_growth',
    label: 'Learning Growth',
    emoji: '📈',
    description: 'Advancing to harder challenges over time.',
  ),
];

/// Get domain metadata by key.
DomainMetadata? getDomainByKey(String key) {
  try {
    return allDomains.firstWhere((d) => d.key == key);
  } catch (e) {
    return null;
  }
}
