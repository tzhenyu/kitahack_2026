import 'package:cloud_firestore/cloud_firestore.dart';
import 'word_timing.dart';

class StoryPage {
  final int pageNumber;
  final String text;
  final String? imageUrl;
  final String? audioUrl;
  final List<WordTiming>? wordTimings;
  final DateTime? createdAt;

  StoryPage({
    required this.pageNumber,
    required this.text,
    this.imageUrl,
    this.audioUrl,
    this.wordTimings,
    this.createdAt,
  });

  factory StoryPage.fromMap(Map<String, dynamic> map) => StoryPage(
    pageNumber: map['page_number'] as int? ?? 0,
    text: map['text'] as String? ?? '',
    imageUrl: map['image_url'] as String?,
    audioUrl: map['audio_url'] as String?,
    wordTimings: _parseWordTimings(map['word_timings']),
    createdAt: _parseDateField(map['created_at']),
  );

  Map<String, dynamic> toMap() => {
    'page_number': pageNumber,
    'text': text,
    if (imageUrl != null) 'image_url': imageUrl,
    if (audioUrl != null) 'audio_url': audioUrl,
    if (wordTimings != null)
      'word_timings': wordTimings!.map((wt) => wt.toMap()).toList(),
    // Note: createdAt excluded from toMap() to avoid Firestore nested entity
    // errors. Firestore does not allow Timestamp/FieldValue inside arrays.
  };

  static List<WordTiming>? _parseWordTimings(dynamic raw) {
    if (raw == null) return null;
    if (raw is! List) return null;
    return raw
        .map((item) => WordTiming.fromMap(item as Map<String, dynamic>))
        .toList();
  }

  static DateTime? _parseDateField(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
