import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../repositories/chat_repository.dart';
import '../services/chat_services.dart';
import '../services/logger_service.dart';

/// ViewModel for the preference-collection chatbot screen.
class ChatViewModel extends ChangeNotifier {
  final ChatRepository _repository;

  ChatViewModel({required ChatRepository repository})
    : _repository = repository;

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _preferencesSaved = false;
  String? _errorMessage;
  String _parentUid = '';
  String _childId = '';

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get preferencesSaved => _preferencesSaved;
  String? get errorMessage => _errorMessage;

  /// Initialises (or resets) the chat session for a specific child.
  ///
  /// Safe to call multiple times — each call clears previous state so
  /// navigating to different children never bleed state.
  void initChat(String parentUid, String childId) {
    _parentUid = parentUid;
    _childId = childId;
    _messages.clear();
    _preferencesSaved = false;
    _errorMessage = null;
    _isLoading = false;
    // Seed with a friendly opening so the user sees a message immediately.
    _messages.add(
      ChatMessage(
        role: 'model',
        text:
            "Hi there! I'll ask you a few quick questions to personalise your child's storybook experience. "
            'First — what language should the stories be told in? '
            '(e.g. Malay, English, Arabic, Tamil)',
      ),
    );
    notifyListeners();
  }

  /// Sends [text] to the model and processes the response.
  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty || _isLoading || _preferencesSaved) return;

    // Append user message to history before sending.
    final userMessage = ChatMessage(role: 'user', text: text.trim());
    _messages.add(userMessage);
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Pass all messages *before* the one just added as history context;
      // ChatService appends the current user turn itself.
      final historyBeforeCurrent = _messages.sublist(0, _messages.length - 1);
      final response = await _repository.sendMessage(
        userMessage.text,
        historyBeforeCurrent,
      );

      if (response is ChatTextResponse) {
        _messages.add(ChatMessage(role: 'model', text: response.text));
      } else if (response is ChatFunctionResponse) {
        // Save preferences and append a confirmation message.
        await _repository.savePreferences(
          _parentUid,
          _childId,
          response.preferences,
        );
        _preferencesSaved = true;
        _messages.add(
          ChatMessage(
            role: 'model',
            text:
                "Great, I've saved your child's preferences! "
                'The storybook experience is now personalised and ready to go. '
                'You can close this chat anytime.',
          ),
        );
        Logger.info('Child preferences saved for $_childId');
      }
    } on Exception catch (e) {
      Logger.error('ChatViewModel.sendMessage error: $e');
      _errorMessage = 'Something went wrong. Please try again.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
