import 'dart:convert';
import 'dart:typed_data';

/// Represents a single message in a chat conversation.
class ChatMessage {
  final String role; // 'user' or 'model'
  final String text;
  final Uint8List?
  imageBytes; // non-null for user messages that include a photo
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.text,
    this.imageBytes,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Converts this message to the Gemini `contents` array entry format.
  ///
  /// When [imageBytes] is present the image is embedded as inline base64 data
  /// so Gemini retains visual context in the conversation history.
  Map<String, dynamic> toContentMap() {
    final parts = <Map<String, dynamic>>[];
    if (imageBytes != null) {
      parts.add({
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(imageBytes!),
        },
      });
    }
    parts.add({
      'text': text.isEmpty && imageBytes != null
          ? '[Image shared by user]'
          : text,
    });
    return {'role': role, 'parts': parts};
  }
}
