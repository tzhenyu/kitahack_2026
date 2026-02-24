/// Represents a vocabulary word extracted from a story for learning purposes.
///
/// Used in the drag-and-drop vocabulary game after story completion.
/// Difficulty levels: 1 (easy, 4-6 chars), 2 (medium, 7-9 chars), 3 (hard, 10+ chars).
class VocabularyWord {
  /// Unique identifier for this vocabulary word.
  final String id;

  /// The word to be learned (lowercased for consistency).
  final String word;

  /// Concise definition in the story's language.
  final String definition;

  /// Example sentence from the story containing this word.
  final String exampleSentence;

  /// Difficulty level: 1 (easy), 2 (medium), 3 (hard).
  /// Based on word length and complexity.
  final int difficultyLevel;

  /// Timestamp when this word was created.
  final DateTime createdAt;

  VocabularyWord({
    required this.id,
    required this.word,
    required this.definition,
    required this.exampleSentence,
    required this.difficultyLevel,
    required this.createdAt,
  });

  /// Factory constructor to create a word with auto-generated ID and timestamp.
  factory VocabularyWord.create({
    required String word,
    required String definition,
    required String exampleSentence,
    required int difficultyLevel,
  }) {
    return VocabularyWord(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      word: word.toLowerCase().trim(),
      definition: definition.trim(),
      exampleSentence: exampleSentence.trim(),
      difficultyLevel: difficultyLevel,
      createdAt: DateTime.now(),
    );
  }

  /// Serializes the word to a map for Firestore storage.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'word': word,
      'definition': definition,
      'example_sentence': exampleSentence,
      'difficulty_level': difficultyLevel,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Deserializes a word from a Firestore map.
  factory VocabularyWord.fromMap(Map<String, dynamic> map) {
    return VocabularyWord(
      id: map['id'] as String? ?? '',
      word: (map['word'] as String? ?? '').toLowerCase().trim(),
      definition: map['definition'] as String? ?? '',
      exampleSentence: map['example_sentence'] as String? ?? '',
      difficultyLevel: map['difficulty_level'] as int? ?? 2,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
    );
  }

  @override
  String toString() =>
      'VocabularyWord(word: $word, difficulty: $difficultyLevel)';

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VocabularyWord && other.word == word;
  }

  @override
  int get hashCode => word.hashCode;
}
