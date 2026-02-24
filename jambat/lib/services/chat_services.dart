import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import 'logger_service.dart';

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
class ChatService {
  final String _apiKey;
  static const String _model = 'gemini-2.0-flash-lite';
  static const String _baseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  ChatService({required String apiKey}) : _apiKey = apiKey;

  static const String _systemInstruction = '''
You are a friendly story preferences assistant helping a parent set up a personalised storybook experience for their child. Your sole purpose is to collect exactly four preferences — nothing more, nothing less.

The four preferences you must collect:
1. **Language / mother tongue** — what language the stories should be told in (e.g. Malay, English, Arabic, Tamil).
2. **Values** — character values the parent wants to instil in their child (e.g. Kindness, Courage, Curiosity). Ask for 1-3 values.
3. **Story themes & favourite topics** — topics the child enjoys (e.g. animals, adventures, magic, space). Ask for 1-3 themes.
4. **Difficulty level** — choose from easy, medium, or hard.

Rules:
- Ask one question at a time — never ask multiple questions in a single reply.
- Keep every reply short (1-2 sentences max).
- Confirm each answer warmly before moving to the next.
- Once all four are collected and confirmed, call the `save_child_preferences` function immediately — do NOT ask any further questions.
- Never discuss topics outside personalising the storybook experience.
- Start by greeting the parent and asking for the language preference first.
''';

  static const Map<String, dynamic> _functionDeclaration = {
    'name': 'save_child_preferences',
    'description':
        'Saves the collected child story preferences to the database. '
        'Call this function exactly once, only after all four preference fields '
        '(mother_tongue, values, themes, difficulty) have been confirmed by the parent.',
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
              'Story themes / favourite topics (e.g. ["animals", "magic"]).',
        },
        'difficulty': {
          'type': 'STRING',
          'enum': ['easy', 'medium', 'hard'],
          'description':
              'Desired difficulty level for vocabulary and story complexity.',
        },
        'favorited_topics': {
          'type': 'ARRAY',
          'items': {'type': 'STRING'},
          'description': 'Optional additional specific topics the child loves.',
        },
      },
      'required': ['mother_tongue', 'values', 'themes', 'difficulty'],
    },
  };

  /// Sends [userText] to Gemini with the full conversation [history] and
  /// returns either a [ChatTextResponse] or a [ChatFunctionResponse].
  Future<ChatResponse> sendMessage(
    String userText,
    List<ChatMessage> history,
  ) async {
    final url = Uri.parse('$_baseUrl/$_model:generateContent?key=$_apiKey');

    final contents = [
      ...history.map((m) => m.toContentMap()),
      {
        'role': 'user',
        'parts': [
          {'text': userText},
        ],
      },
    ];

    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': _systemInstruction},
        ],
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
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );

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
