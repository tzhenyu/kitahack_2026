import 'package:flutter/material.dart';
import '../services/chat_services.dart';

class ChatViewModel extends ChangeNotifier {
  final ChatService _chatService;
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  ChatViewModel({required ChatService chatService}) : _chatService = chatService;

  List<Map<String, String>> get messages => _messages;
  bool get isLoading => _isLoading;

  Future<void> sendMessage(String text) async {
    if (text.isEmpty) return;

    _messages.add({'role': 'user', 'text': text});
    _isLoading = true;
    notifyListeners();

    try {
      final reply = await _chatService.sendMessage(text);
      _messages.add({'role': 'bot', 'text': reply});
    } catch (e) {
      _messages.add({'role': 'bot', 'text': 'Sorry, something went wrong: $e'});
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
