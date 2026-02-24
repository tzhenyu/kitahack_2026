/// Represents a single message in a chat conversation.
class ChatMessage {
  final String role; // 'user' or 'model'
  final String text;
  final DateTime timestamp;

  ChatMessage({required this.role, required this.text, DateTime? timestamp})
    : timestamp = timestamp ?? DateTime.now();

  /// Converts this message to the Gemini `contents` array entry format.
  Map<String, dynamic> toContentMap() => {
    'role': role,
    'parts': [
      {'text': text},
    ],
  };
}
