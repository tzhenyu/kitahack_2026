import 'package:cloud_firestore/cloud_firestore.dart';
import 'story_page.dart';
import 'story_outline.dart';

class StoryModel {
  final String id;
  final String title;
  final String description;
  final List<StoryPage> pages;
  final String sessionType; // e.g., "storybook", "puzzle", "draw_and_guess"
  final Map<String, dynamic>?
  metadata; // Additional context (location, difficulty, etc.)
  final bool ready;
  final int priority; // 0 = regular, 1 = context-specific, 2 = urgent
  final DateTime? createdAt;
  final DateTime? generatedAt;
  final StoryOutline?
  outline; // Story structure for consistency and future regeneration
  final bool completed; // Whether child has finished story + vocabulary game
  final DateTime? completedAt; // Timestamp when story was completed

  StoryModel({
    required this.id,
    required this.title,
    required this.description,
    required this.pages,
    this.sessionType = 'storybook',
    this.metadata,
    this.ready = false,
    this.priority = 2,
    this.createdAt,
    this.generatedAt,
    this.outline,
    this.completed = false,
    this.completedAt,
  });

  factory StoryModel.fromMap(Map<String, dynamic> map, String id) {
    final pagesData = map['pages'] as List? ?? [];
    final pages = pagesData
        .map((p) => StoryPage.fromMap(p as Map<String, dynamic>))
        .toList();

    // Debug: Check what fields are available
    print(
      'DEBUG StoryModel.fromMap - Available fields: ${map.keys.join(", ")}',
    );
    print(
      'DEBUG StoryModel.fromMap - Has outline field: ${map.containsKey('outline')}',
    );
    print(
      'DEBUG StoryModel.fromMap - Has vocabulary_words field: ${map.containsKey('vocabulary_words')}',
    );
    if (map['vocabulary_words'] != null) {
      final vocabWords = map['vocabulary_words'] as List?;
      print(
        'DEBUG StoryModel.fromMap - vocabulary_words count: ${vocabWords?.length ?? 0}',
      );
    }

    // Deserialize outline if present
    StoryOutline? outline;
    if (map['outline'] != null) {
      outline = StoryOutline.fromMap(
        map['outline'] as Map<String, dynamic>,
        '${id}_outline',
      );
      print('DEBUG: Loaded outline from outline field');
    } else if (map['vocabulary_words'] != null) {
      // Reconstruct minimal outline from vocabulary_words field
      // (used when loading from Firestore where full outline is not stored)
      print('DEBUG: Reconstructing outline from vocabulary_words field');
      outline = StoryOutline.fromMap({
        'title': map['title'] ?? 'Untitled',
        'description': map['description'] ?? '',
        'pages': [],
        'characters': [],
        'vocabulary_words': map['vocabulary_words'],
        'art_style_instruction': '',
        'color_palette': '',
        'visual_seed': 0,
        'created_at': DateTime.now().toIso8601String(),
      }, '${id}_outline');
      print(
        'DEBUG: Reconstructed outline with ${outline.vocabularyWords.length} vocabulary words',
      );
    } else {
      print(
        'DEBUG: No outline or vocabulary_words found - outline will be null',
      );
    }

    return StoryModel(
      id: id,
      title: map['title'] as String? ?? 'Untitled Story',
      description: map['description'] as String? ?? '',
      pages: pages,
      sessionType: map['session_type'] as String? ?? 'storybook',
      metadata: map['metadata'] as Map<String, dynamic>?,
      ready: map['ready'] as bool? ?? false,
      priority: map['priority'] as int? ?? 2,
      createdAt: _parseDateField(map['created_at']),
      generatedAt: _parseDateField(map['generated_at']),
      outline: outline,
      completed: map['completed'] as bool? ?? false,
      completedAt: _parseDateField(map['completed_at']),
    );
  }

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'pages': pages.map((p) => p.toMap()).toList(),
    'session_type': sessionType,
    if (metadata != null) 'metadata': metadata,
    'ready': ready,
    'priority': priority,
    if (createdAt != null) 'created_at': Timestamp.fromDate(createdAt!),
    if (generatedAt != null) 'generated_at': Timestamp.fromDate(generatedAt!),
    // Include outline so _sanitizeForFirestore can extract vocabulary_words
    // The full outline will be filtered out, but vocabulary_words will be preserved
    if (outline != null) 'outline': outline!.toMap(),
    'completed': completed,
    if (completedAt != null) 'completed_at': Timestamp.fromDate(completedAt!),
  };

  int get pageCount => pages.length;
  bool get isEmpty => pages.isEmpty;

  static DateTime? _parseDateField(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
