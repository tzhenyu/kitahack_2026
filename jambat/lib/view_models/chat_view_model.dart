import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/chat_message.dart';
import '../repositories/chat_repository.dart';
import '../services/chat_services.dart';
import '../services/location_service.dart';
import '../services/logger_service.dart';

/// ViewModel for the preference-collection chatbot screen.
class ChatViewModel extends ChangeNotifier {
  final ChatRepository _repository;
  final LocationService? _locationService;

  ChatViewModel({
    required ChatRepository repository,
    LocationService? locationService,
  }) : _repository = repository,
       _locationService = locationService;

  final List<ChatMessage> _messages = [];
  bool _isLoading = false;
  bool _preferencesSaved = false;
  String? _errorMessage;
  String _parentUid = '';
  String _childId = '';
  Uint8List? _pendingImageBytes;
  String? _deviceCountry;

  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  bool get preferencesSaved => _preferencesSaved;
  String? get errorMessage => _errorMessage;
  Uint8List? get pendingImageBytes => _pendingImageBytes;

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
    _pendingImageBytes = null;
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

    // Attempt to fetch device country asynchronously (fire-and-forget).
    // This will prompt the OS permission dialog if needed.
    () async {
      try {
        final country = await _locationService?.getCountry();
        if (country != null && country.isNotEmpty) {
          _deviceCountry = country;
          notifyListeners();
        }
      } catch (e) {
        // ignore; fallback will be applied server-side or via locale
      }
    }();
  }

  /// Opens the device gallery and stores the picked image as pending.
  Future<void> pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 70,
        maxWidth: 1024,
      );
      if (picked != null) {
        _pendingImageBytes = await picked.readAsBytes();
        notifyListeners();
      }
    } on PlatformException catch (e) {
      Logger.error('Image picker failed: $e');
      _errorMessage =
          'Could not open image picker. Please check app permissions.';
      notifyListeners();
    } on Exception catch (e) {
      Logger.error('Image picker unexpected error: $e');
      _errorMessage = 'Failed to pick image. Please try again.';
      notifyListeners();
    }
  }

  /// Clears the currently staged image without sending.
  void clearPendingImage() {
    _pendingImageBytes = null;
    notifyListeners();
  }

  /// Sends [text] (and the pending image, if any) to the model.
  Future<void> sendMessage(String text) async {
    final trimmedText = text.trim();
    final hasContent = trimmedText.isNotEmpty || _pendingImageBytes != null;
    if (!hasContent || _isLoading || _preferencesSaved) return;

    // Capture and clear pending image before async gap.
    final imageBytes = _pendingImageBytes;
    _pendingImageBytes = null;

    // Append user message to history before sending.
    final userMessage = ChatMessage(
      role: 'user',
      text: trimmedText,
      imageBytes: imageBytes,
    );
    _messages.add(userMessage);
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Pass all messages *before* the one just added as history context;
      // ChatService appends the current user turn itself.
      final historyBeforeCurrent = _messages.sublist(0, _messages.length - 1);
      Logger.info(
        'Sending message. current device_country=${_deviceCountry ?? 'null'}',
      );
      final response = await _repository.sendMessage(
        userMessage.text,
        historyBeforeCurrent,
        imageBytes: imageBytes,
        deviceCountry: _deviceCountry,
      );

      if (response is ChatTextResponse) {
        _messages.add(ChatMessage(role: 'model', text: response.text));
      } else if (response is ChatFunctionResponse) {
        Logger.info(
          'Function response received; device_country before save=${_deviceCountry ?? 'null'}',
        );
        // Ensure we have a device country at save time. If not available yet,
        // attempt a last-ditch synchronous fetch (await) before saving.
        String? finalCountry = _deviceCountry;
        if ((finalCountry == null || finalCountry.isEmpty) &&
            _locationService != null) {
          try {
            finalCountry = await _locationService!.getCountry();
            if (finalCountry != null && finalCountry.isNotEmpty) {
              _deviceCountry = finalCountry;
            }
          } catch (e) {
            // ignore and continue with whatever value we have
          }
        }

        // Merge device country (if available) into the preferences map
        final merged = Map<String, dynamic>.from(response.preferences);
        if (finalCountry != null && finalCountry.isNotEmpty) {
          merged['device_country'] = finalCountry;
        }

        // Save preferences and append a confirmation message.
        await _repository.savePreferences(_parentUid, _childId, merged);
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
