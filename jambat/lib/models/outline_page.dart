/// Represents a single page's structure before narrative expansion.
///
/// Holds the outline and scene description for a page, which will be
/// expanded into full narrative text and used for image generation.
class OutlinePage {
  /// Page number (1-indexed).
  final int pageNumber;

  /// Brief plot summary for this page (15-30 words).
  /// Used for audio generation and outline purposes.
  final String summary;

  /// Detailed scene description for image generation.
  /// Describes what should appear in the page's illustration.
  final String imageDescription;

  /// Additional context for the scene
  /// (location, time of day, mood, atmosphere).
  final String sceneContext;

  /// Creates a new outline page.
  OutlinePage({
    required this.pageNumber,
    required this.summary,
    required this.imageDescription,
    required this.sceneContext,
  });

  /// Serializes the page to a map for Firestore storage.
  Map<String, dynamic> toMap() {
    return {
      'page_number': pageNumber,
      'summary': summary,
      'image_description': imageDescription,
      'scene_context': sceneContext,
    };
  }

  /// Deserializes a page from a Firestore map.
  factory OutlinePage.fromMap(Map<String, dynamic> map) {
    return OutlinePage(
      pageNumber: map['page_number'] as int? ?? 0,
      summary: map['summary'] as String? ?? '',
      imageDescription: map['image_description'] as String? ?? '',
      sceneContext: map['scene_context'] as String? ?? '',
    );
  }

  @override
  String toString() => 'OutlinePage(pageNumber: $pageNumber)';
}
