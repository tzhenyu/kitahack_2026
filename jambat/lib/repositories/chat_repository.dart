import 'dart:typed_data';
import '../models/chat_message.dart';
import '../services/chat_services.dart';
import '../services/firestore_service.dart';
import '../services/logger_service.dart';

/// Abstract interface for the preference-collection chat feature.
abstract class ChatRepository {
  /// Sends [userText] (and optionally [imageBytes]) with the full conversation
  /// [history] and returns a [ChatResponse].
  Future<ChatResponse> sendMessage(
    String userText,
    List<ChatMessage> history, {
    Uint8List? imageBytes,
    String? deviceCountry,
  });

  /// Persists [prefs] onto the child document in Firestore, merging only
  /// the provided fields so unrelated profile data is preserved.
  Future<void> savePreferences(
    String parentUid,
    String childId,
    Map<String, dynamic> prefs,
  );
}

/// Concrete implementation backed by [ChatService] (Gemini) and
/// [FirestoreService].
class GeminiChatRepository implements ChatRepository {
  final ChatService _chatService;
  final FirestoreService _firestoreService;

  GeminiChatRepository({
    required ChatService chatService,
    required FirestoreService firestoreService,
  }) : _chatService = chatService,
       _firestoreService = firestoreService;

  @override
  Future<ChatResponse> sendMessage(
    String userText,
    List<ChatMessage> history, {
    Uint8List? imageBytes,
    String? deviceCountry,
  }) => _chatService.sendMessage(
        userText,
        history,
        imageBytes: imageBytes,
        deviceCountry: deviceCountry,
      );

  @override
  Future<void> savePreferences(
    String parentUid,
    String childId,
    Map<String, dynamic> prefs,
  ) async {
    Logger.info('Saving chat preferences for child $childId: $prefs');
    await _firestoreService.updateChildPreferences(parentUid, childId, prefs);
  }
}
