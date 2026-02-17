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
  });

  factory StoryModel.fromMap(Map<String, dynamic> map, String id) {
    final pagesData = map['pages'] as List? ?? [];
    final pages = pagesData
        .map((p) => StoryPage.fromMap(p as Map<String, dynamic>))
        .toList();

    // Deserialize outline if present
    StoryOutline? outline;
    if (map['outline'] != null) {
      outline = StoryOutline.fromMap(
        map['outline'] as Map<String, dynamic>,
        '${id}_outline',
      );
    } else if (map['vocabulary_words'] != null) {
      // Reconstruct minimal outline from vocabulary_words field
      // (used when loading from Firestore where full outline is not stored)
      outline = StoryOutline.fromMap({
        'title': map['title'] ?? 'Untitled',
        'description': map['description'] ?? '',
        'pages': [],
        'characters': [],
        'vocabulary_words': map['vocabulary_words'],
        'art_style_instruction': '',
        'color_palette': '',
        'visual_seed': '',
      }, '${id}_outline');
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
    // Note: outline is excluded from Firestore storage to avoid nested array issues
    // The outline has already been used to generate the narrative and images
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
