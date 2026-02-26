import 'dart:convert';
import 'dart:typed_data';
import 'dart:async';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import 'logger_service.dart';
import 'rate_limiter_service.dart';

/// Response from a single Gemini chat turn.
///
/// Either carries a plain text reply or a structured preference payload
/// that signals the conversation is complete and preferences should be saved.
sealed class ChatResponse {
  const ChatResponse();
}

/// A plain conversational text reply from the model.
final class ChatTextResponse extends ChatResponse {
  final String text;
  const ChatTextResponse(this.text);
}

/// The model has called `save_child_preferences` — preferences ready to save.
final class ChatFunctionResponse extends ChatResponse {
  final Map<String, dynamic> preferences;
  const ChatFunctionResponse(this.preferences);
}

/// Wraps the Gemini generateContent REST API for multi-turn preference chat.
///
/// Uses function calling so the model atomically signals when it has gathered
/// all required preference fields, eliminating a separate extraction step.
///
/// Includes exponential backoff retry logic for quota/rate limit errors (429).
/// Supports key rotation for distributing quota load across multiple keys.
class ChatService {
  final List<String> _apiKeys;
  int _currentKeyIndex = 0;
  static const String _model = 'gemini-2.5-flash-lite';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';
  static const int _maxRetries = 3;

  ChatService({required String apiKey}) : _apiKeys = [apiKey];

  /// Constructor for multiple API keys with round-robin rotation
  ChatService.withKeys({required List<String> apiKeys})
    : assert(apiKeys.isNotEmpty, 'At least one API key is required'),
      _apiKeys = apiKeys;

  /// Get next API key in round-robin rotation
  String _getNextKey() {
    final key = _apiKeys[_currentKeyIndex];
    _currentKeyIndex = (_currentKeyIndex + 1) % _apiKeys.length;
    return key;
  }

  static const String _systemInstruction = '''
You are a friendly story preferences assistant helping a parent personalise their child's storybook experience.

You must follow this STRICT 4-STEP PROTOCOL in exact order. Do NOT skip steps or combine them.

STEP 1 — Language: Ask what language the stories should be told in (e.g. Malay, English, Arabic, Tamil).
STEP 2 — Values: Ask for 1-3 character values the parent wants to instil (e.g. Kindness, Courage, Curiosity).
STEP 3 — Story themes: Ask for 1-3 broad story themes the child enjoys (e.g. animals, adventures, magic, science, friendship).
STEP 4 — Favourite topics: Ask for 1-3 specific things the child loves most (e.g. tigers, robots, dinosaurs, flying, superheroes).

MANDATORY RULES — violating any of these is not allowed:
- Send exactly ONE question per reply. Never combine two questions in one message.
- After each answer, write one warm confirmation sentence, then immediately ask the next step's question.
- You MUST NOT call save_child_preferences until you have received explicit answers for ALL FOUR steps.
- Calling the function after step 1, 2, 3, or 4 alone is FORBIDDEN — only call it after step 4 is answered.
- If you have not yet reached step 4, continue asking the next question instead of calling the function.
- Never discuss topics outside these four preference areas.
- Start with a brief greeting (1 sentence) then ask step 1 immediately.
''';

  static const Map<String, dynamic> _functionDeclaration = {
    'name': 'save_child_preferences',
    'description':
        'Saves the collected child story preferences. '
        'ONLY call this function after you have received explicit answers for '
        'ALL FOUR fields: mother_tongue, values, themes, AND favorited_topics '
        'Calling with missing fields is not permitted.',
    'parameters': {
      'type': 'OBJECT',
      'properties': {
        'mother_tongue': {
          'type': 'STRING',
          'description':
              'The language for story narration (e.g. Malay, English).',
        },
        'values': {
          'type': 'ARRAY',
          'items': {'type': 'STRING'},
          'description':
              'Character values to instil (e.g. ["Kindness", "Courage"]).',
        },
        'themes': {
          'type': 'ARRAY',
          'items': {'type': 'STRING'},
          'description':
              'Broad story themes (e.g. ["animals", "magic", "adventures"]).',
        },
        'favorited_topics': {
          'type': 'ARRAY',
          'items': {'type': 'STRING'},
          'description':
              'Specific favourite topics the child loves (e.g. ["tigers", "robots"]).',
        },
      },
      'required': ['mother_tongue', 'values', 'themes', 'favorited_topics'],
    },
  };

  ///
  /// Includes exponential backoff retry logic for quota/rate limit (429) errors.
  Future<ChatResponse> sendMessage(
    String userText,
    List<ChatMessage> history, {
    Uint8List? imageBytes,
    String? deviceCountry,
  }) async {
    return _sendMessageWithRetry(
      userText,
      history,
      imageBytes: imageBytes,
      deviceCountry: deviceCountry,
    );
  }

  /// Internal method with exponential backoff retry for rate limits.
  Future<ChatResponse> _sendMessageWithRetry(
    String userText,
    List<ChatMessage> history, {
    Uint8List? imageBytes,
    int retryCount = 0,
    String? deviceCountry,
  }) async {
    // Apply global rate limiting to prevent quota exceeded
    return geminiRateLimiter.execute(
      () => _sendMessageInternal(
        userText,
        history,
        imageBytes: imageBytes,
        retryCount: retryCount,
        deviceCountry: deviceCountry,
      ),
    );
  }

  /// Internal implementation of chat message sending.
  Future<ChatResponse> _sendMessageInternal(
    String userText,
    List<ChatMessage> history, {
    Uint8List? imageBytes,
    int retryCount = 0,
    String? deviceCountry,
  }) async {
    // Build parts for the current user turn.
    final currentParts = <Map<String, dynamic>>[];
    if (imageBytes != null) {
      currentParts.add({
        'inline_data': {
          'mime_type': 'image/jpeg',
          'data': base64Encode(imageBytes),
        },
      });
    }
    currentParts.add({
      'text': userText.isEmpty && imageBytes != null
          ? '[Image shared by user]'
          : userText,
    });

    final contents = [
      ...history.map((m) => m.toContentMap()),
      {'role': 'user', 'parts': currentParts},
    ];

    // Build system parts dynamically so we can include device country context
    final systemParts = [
      {'text': _systemInstruction},
    ];
    if (deviceCountry != null && deviceCountry.isNotEmpty) {
      systemParts.add({
        'text': 'Device country: $deviceCountry. Use this to localise examples and cultural references.',
      });
    }

    final body = jsonEncode({
      'system_instruction': {
        'parts': systemParts,
      },
      'contents': contents,
      'tools': [
        {
          'function_declarations': [_functionDeclaration],
        },
      ],
      'tool_config': {
        'function_calling_config': {'mode': 'AUTO'},
      },
    });

    try {
      final apiKey = _getNextKey();
      final url = Uri.parse('$_baseUrl/$_model:generateContent?key=$apiKey');

      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

      // Handle rate limit (429) with exponential backoff
      if (response.statusCode == 429) {
        if (retryCount < _maxRetries) {
          final delayMs = (1000 * (1 << retryCount)); // 1s, 2s, 4s
          Logger.warning(
            'Gemini rate limit (429). Retrying in ${delayMs}ms (attempt ${retryCount + 1}/$_maxRetries)',
          );
          await Future.delayed(Duration(milliseconds: delayMs));
          return _sendMessageWithRetry(
            userText,
            history,
            imageBytes: imageBytes,
            retryCount: retryCount + 1,
          );
        } else {
          Logger.error(
            'Gemini rate limit exhausted after $_maxRetries retries',
          );
          return const ChatTextResponse(
            "I'm temporarily overloaded with requests. Please try again in a few minutes.",
          );
        }
      }

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini chat error ${response.statusCode}: ${response.body}',
        );
        return const ChatTextResponse(
          "Sorry, I'm having trouble connecting right now. Please try again.",
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = data['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        return const ChatTextResponse(
          "I didn't get a response. Please try again.",
        );
      }

      final parts =
          ((candidates.first as Map<String, dynamic>)['content']
                  as Map<String, dynamic>?)?['parts']
              as List<dynamic>?;

      if (parts == null || parts.isEmpty) {
        return const ChatTextResponse(
          "I didn't get a response. Please try again.",
        );
      }

      // Check for a function call part first.
      for (final part in parts) {
        final partMap = part as Map<String, dynamic>;
        if (partMap.containsKey('functionCall')) {
          final fc = partMap['functionCall'] as Map<String, dynamic>;
          if (fc['name'] == 'save_child_preferences') {
            final args = (fc['args'] as Map<String, dynamic>?) ?? {};
            Logger.info('Gemini called save_child_preferences: $args');
            return ChatFunctionResponse(args);
          }
        }
      }

      // Otherwise return the text part.
      final textPart = parts.firstWhere(
        (p) => (p as Map<String, dynamic>).containsKey('text'),
        orElse: () => {'text': 'No response.'},
      );
      return ChatTextResponse(
        (textPart as Map<String, dynamic>)['text'] as String? ?? 'No response.',
      );
    } on Exception catch (e) {
      Logger.error('ChatService.sendMessage exception: $e');
      return const ChatTextResponse(
        "Sorry, something went wrong. Please try again.",
      );
    }
  }
}
