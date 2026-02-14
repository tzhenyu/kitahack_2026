import 'package:cloud_firestore/cloud_firestore.dart';

class StoryPage {
  final int pageNumber;
  final String text;
  final String? imageUrl;
  final String? audioUrl;
  final DateTime? createdAt;

  StoryPage({
    required this.pageNumber,
    required this.text,
    this.imageUrl,
    this.audioUrl,
    this.createdAt,
  });

  factory StoryPage.fromMap(Map<String, dynamic> map) => StoryPage(
    pageNumber: map['page_number'] as int? ?? 0,
    text: map['text'] as String? ?? '',
    imageUrl: map['image_url'] as String?,
    audioUrl: map['audio_url'] as String?,
    createdAt: _parseDateField(map['created_at']),
  );

  Map<String, dynamic> toMap() => {
    'page_number': pageNumber,
    'text': text,
    if (imageUrl != null) 'image_url': imageUrl,
    if (audioUrl != null) 'audio_url': audioUrl,
    // Note: createdAt excluded from toMap() to avoid Firestore nested entity
    // errors. Firestore does not allow Timestamp/FieldValue inside arrays.
  };

  static DateTime? _parseDateField(dynamic raw) {
    if (raw == null) return null;
    if (raw is Timestamp) return raw.toDate();
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }
}
