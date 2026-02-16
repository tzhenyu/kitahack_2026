import 'character_description.dart';
import 'outline_page.dart';
import 'vocabulary_word.dart';

/// Master template for entire story generation, ensures character and style consistency.
///
/// Contains the story structure (pages), characters with detailed descriptions,
/// and visual guidelines that should be used across all generated images and narrative.
class StoryOutline {
  /// Unique identifier for this outline.
  final String id;

  /// Story title.
  final String title;

  /// One-sentence story summary.
  final String description;

  /// List of page outlines (5-8 pages).
  /// Pages should be sorted by pageNumber.
  final List<OutlinePage> pages;

  /// All characters in the story with detailed descriptions
  /// for ensuring visual consistency across images.
  final List<CharacterDescription> characters;

  /// Vocabulary words extracted from the story (8-12 words).
  /// Used for the post-story drag-and-drop vocabulary game.
  final List<VocabularyWord> vocabularyWords;

  /// Art style instruction for all images
  /// (e.g., "watercolor children's book, bright colors, soft edges").
  final String artStyleInstruction;

  /// Color scheme to be used consistently across all images
  /// (e.g., "warm browns, sky blue, forest green").
  final String colorPalette;

  /// Seed for deterministic image style generation.
  /// Helps ensure visual consistency across image batches.
  final int visualSeed;

  /// Timestamp when this outline was created.
  final DateTime createdAt;

  /// Creates a new story outline.
  StoryOutline({
    required this.id,
    required this.title,
    required this.description,
    required this.pages,
    required this.characters,
    required this.vocabularyWords,
    required this.artStyleInstruction,
    required this.colorPalette,
    required this.visualSeed,
    required this.createdAt,
  });

  /// Returns concatenated page summaries for audio generation.
  ///
  /// Format: "Page 1: {summary}. Page 2: {summary}. ..."
  /// This provides a quick synopsis while maintaining page-by-page context.
  String toSummaryText() {
    final sortedPages = List<OutlinePage>.from(pages)
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));

    return sortedPages
        .map((page) => 'Page ${page.pageNumber}: ${page.summary}')
        .join(' ');
  }

  /// Serializes the outline to a map for Firestore storage.
  ///
  /// Includes nested serialization of pages and characters.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'pages': pages.map((page) => page.toMap()).toList(),
      'characters': characters.map((char) => char.toMap()).toList(),
      'vocabulary_words': vocabularyWords.map((word) => word.toMap()).toList(),
      'art_style_instruction': artStyleInstruction,
      'color_palette': colorPalette,
      'visual_seed': visualSeed,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Deserializes an outline from a Firestore map.
  ///
  /// Handles nested deserialization of pages and characters.
  factory StoryOutline.fromMap(Map<String, dynamic> map, String id) {
    final pagesData = map['pages'] as List<dynamic>? ?? [];
    final charactersData = map['characters'] as List<dynamic>? ?? [];
    final vocabularyData = map['vocabulary_words'] as List<dynamic>? ?? [];

    return StoryOutline(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      pages: pagesData
          .map((page) => OutlinePage.fromMap(page as Map<String, dynamic>))
          .toList(),
      characters: charactersData
          .map(
            (char) =>
                CharacterDescription.fromMap(char as Map<String, dynamic>),
          )
          .toList(),
      vocabularyWords: vocabularyData
          .map((word) => VocabularyWord.fromMap(word as Map<String, dynamic>))
          .toList(),
      artStyleInstruction: map['art_style_instruction'] as String? ?? '',
      colorPalette: map['color_palette'] as String? ?? '',
      visualSeed: map['visual_seed'] as int? ?? 0,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : DateTime.now(),
    );
  }

  @override
  String toString() =>
      'StoryOutline(title: $title, pages: ${pages.length}, characters: ${characters.length}, vocab: ${vocabularyWords.length})';
}
