import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/story_model.dart';
import '../models/story_page.dart';
import '../models/preferences.dart';
import 'logger_service.dart';

class GenerativeAIService {
  final String _apiKey;
  static const String _geminiApiUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  GenerativeAIService({required String apiKey}) : _apiKey = apiKey;

  /// Generate story content with text and structured pages
  Future<StoryModel?> generateStoryText(
    GamePreferences preferences, {
    String? contextTag,
  }) async {
    try {
      Logger.info('Generating story for ${preferences.name}...');

      final prompt = _buildStoryPrompt(preferences, contextTag);
      final response = await http.post(
        Uri.parse(
          '$_geminiApiUrl/gemini-2.5-flash-lite:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
              ],
            },
          ],
          'generationConfig': {
            'temperature': 0.7,
            'topP': 0.95,
            'maxOutputTokens': 2048,
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final text =
          data['candidates']?[0]?['content']?['parts']?[0]?['text']
              as String? ??
          '';

      if (text.isEmpty) {
        Logger.error('Empty response from Gemini text generation');
        return null;
      }

      // Parse the JSON response into StoryModel
      final story = _parseStoryResponse(text, preferences);
      Logger.info(
        'Story generated successfully with ${story?.pageCount ?? 0} pages',
      );
      return story;
    } catch (e) {
      Logger.error('Failed to generate story: $e');
      return null;
    }
  }

  /// Generate image for a story page (returns base64 data, not a URL)
  Future<String?> generateStoryImage(String description) async {
    try {
      Logger.info('Generating image for: $description');

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/imagen-4.0-generate-001:predict',
        ),
        headers: {
          'x-goog-api-key': _apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'instances': [
            {'prompt': description},
          ],
          'parameters': {'sampleCount': 1},
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Imagen API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final predictions = data['predictions'] as List? ?? [];

      if (predictions.isEmpty) {
        Logger.error('No predictions in Imagen response');
        return null;
      }

      final prediction = predictions[0] as Map<String, dynamic>;
      final bytesBase64 = prediction['bytesBase64Encoded'] as String?;

      if (bytesBase64 == null) {
        Logger.error('No image data in Imagen response');
        return null;
      }

      Logger.info('Image generated successfully');
      return bytesBase64; // Return raw base64 data
    } catch (e) {
      Logger.error('Failed to generate image: $e');
      return null;
    }
  }

  /// Generate audio using Gemini TTS and store to Firebase Cloud Storage
  Future<String?> generateAudio(
    String text, {
    String? storyId,
    int? pageNumber,
  }) async {
    try {
      Logger.info('Generating audio for text (${text.length} chars)...');

      final response = await http.post(
        Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash-preview-tts:generateContent?key=$_apiKey',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': text},
              ],
            },
          ],
          'generationConfig': {
            'responseModalities': ['AUDIO'],
            'speechConfig': {
              'voiceConfig': {
                'prebuiltVoiceConfig': {
                  'voiceName': 'Puck',
                }
              }
            }
          },
        }),
      );

      if (response.statusCode != 200) {
        Logger.error(
          'Gemini TTS API error: ${response.statusCode} - ${response.body}',
        );
        return null;
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final audioBase64 = data['candidates']?[0]?['content']?['parts']?[0]
          ?['inlineData']?['data'] as String?;

      if (audioBase64 == null) {
        Logger.error('No audio data in Gemini TTS response');
        return null;
      }

      Logger.info('Audio generated successfully, uploading to Cloud Storage...');

      // Ensure user is authenticated before upload
      await _ensureAuthenticated();

      // Convert base64 to bytes (raw PCM data)
      final pcmBytes = base64Decode(audioBase64);

      // Wrap raw PCM data in WAV container
      // Gemini TTS outputs: s16le 24000Hz mono
      final wavBytes = _wrapPcmInWav(pcmBytes, sampleRate: 24000, channels: 1);

      // Generate storage path
      final storagePath = storyId != null && pageNumber != null
          ? 'stories/$storyId/audio/page_$pageNumber.wav'
          : 'audio/${DateTime.now().millisecondsSinceEpoch}.wav';

      // Upload to Firebase Cloud Storage
      final storageRef = FirebaseStorage.instance.ref().child(storagePath);
      await storageRef.putData(wavBytes);

      final downloadUrl = await storageRef.getDownloadURL();
      Logger.info('Audio uploaded to Cloud Storage: $downloadUrl');

      return downloadUrl; // Return Cloud Storage download URL
    } catch (e) {
      Logger.error('Failed to generate audio: $e');
      return null;
    }
  }

  /// Ensure user is authenticated for Firebase operations
  Future<void> _ensureAuthenticated() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      
      if (user != null) {
        Logger.info('User already authenticated: ${user.uid}');
        return;
      }

      // Sign in anonymously if not authenticated
      Logger.info('No authenticated user, signing in anonymously...');
      await FirebaseAuth.instance.signInAnonymously();
      Logger.info('Anonymous authentication successful');
    } catch (e) {
      Logger.error('Authentication error: $e');
      rethrow;
    }
  }

  /// Wrap raw PCM audio data in WAV file format
  /// Gemini TTS returns raw PCM (s16le format)
  Uint8List _wrapPcmInWav(
    List<int> pcmData, {
    int sampleRate = 24000,
    int channels = 1,
    int bitsPerSample = 16,
  }) {
    final byteRate = sampleRate * channels * (bitsPerSample ~/ 8);
    final blockAlign = channels * (bitsPerSample ~/ 8);
    final subchunk2Size = pcmData.length;
    final chunkSize = 36 + subchunk2Size;

    final wavHeader = <int>[
      // "RIFF" chunk descriptor
      0x52, 0x49, 0x46, 0x46, // "RIFF"
      chunkSize & 0xff,
      (chunkSize >> 8) & 0xff,
      (chunkSize >> 16) & 0xff,
      (chunkSize >> 24) & 0xff,
      0x57, 0x41, 0x56, 0x45, // "WAVE"

      // "fmt " sub-chunk
      0x66, 0x6d, 0x74, 0x20, // "fmt "
      0x10, 0x00, 0x00, 0x00, // Subchunk1Size (16 for PCM)
      0x01, 0x00, // AudioFormat (1 for PCM)
      channels & 0xff, 0x00, // NumChannels
      sampleRate & 0xff,
      (sampleRate >> 8) & 0xff,
      (sampleRate >> 16) & 0xff,
      (sampleRate >> 24) & 0xff,
      byteRate & 0xff,
      (byteRate >> 8) & 0xff,
      (byteRate >> 16) & 0xff,
      (byteRate >> 24) & 0xff,
      blockAlign & 0xff, 0x00, // BlockAlign
      bitsPerSample & 0xff, 0x00, // BitsPerSample

      // "data" sub-chunk
      0x64, 0x61, 0x74, 0x61, // "data"
      subchunk2Size & 0xff,
      (subchunk2Size >> 8) & 0xff,
      (subchunk2Size >> 16) & 0xff,
      (subchunk2Size >> 24) & 0xff,
    ];

    Logger.info(
      'Creating WAV file: ${pcmData.length} bytes PCM, '
      '${sampleRate}Hz, $channels ch, ${bitsPerSample}bit',
    );

    return Uint8List.fromList([...wavHeader, ...pcmData]);
  }

  /// Build the prompt for story generation
  String _buildStoryPrompt(GamePreferences preferences, String? contextTag) {
    final themes = preferences.themes.join(', ');
    final values = preferences.values?.join(', ') ?? 'kindness and courage';
    final difficulty = preferences.difficulty;

    return '''
You are a creative children's story writer. Generate an engaging story for a child named ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Child's Age: Approximately 5-10 years old
- Difficulty Level: $difficulty
- Story Themes: $themes
- Core Values to Highlight: $values
- Story Duration: ${preferences.preferredDurationMinutes ?? 15} minutes reading time
${contextTag != null ? '- Context: $contextTag' : ''}

INSTRUCTIONS:
1. Create a 5-8 page story with text and illustrations descriptions
2. Each page should have 50-100 words of engaging narrative
3. Make it age-appropriate, fun, and educational
4. End with a positive moral or lesson

RESPONSE FORMAT (IMPORTANT - must be valid JSON):
{
  "title": "Story Title Here",
  "description": "One sentence summary",
  "pages": [
    {
      "page_number": 1,
      "text": "Page 1 narrative text...",
      "image_description": "Description for illustration (be specific and colorful)"
    },
    {
      "page_number": 2,
      "text": "Page 2 narrative text...",
      "image_description": "Description for illustration..."
    }
  ]
}

Generate the story now:
    ''';
  }

  /// Parse the story response from Gemini into a StoryModel
  StoryModel? _parseStoryResponse(
    String response,
    GamePreferences preferences,
  ) {
    try {
      // Extract JSON from response (in case there's extra text)
      final jsonMatch = RegExp(r'\{[\s\S]*\}').firstMatch(response);
      if (jsonMatch == null) {
        Logger.warning('No JSON found in response');
        return null;
      }

      final jsonStr = jsonMatch.group(0)!;
      final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;

      final pages = <StoryPage>[];
      final pagesData = decoded['pages'] as List? ?? [];

      for (var pageData in pagesData) {
        final page = pageData as Map<String, dynamic>;
        pages.add(
          StoryPage(
            pageNumber: page['page_number'] as int? ?? pages.length,
            text: page['text'] as String? ?? '',
            imageUrl: null, // Will be generated separately
            audioUrl: null, // Will be generated separately
            createdAt: DateTime.now(),
          ),
        );
      }

      return StoryModel(
        id: 'story_${DateTime.now().millisecondsSinceEpoch}',
        title: decoded['title'] as String? ?? 'Untitled',
        description: decoded['description'] as String? ?? '',
        pages: pages,
        sessionType: 'storybook',
        metadata: {
          'child_id': preferences.id,
          'image_descriptions': (decoded['pages'] as List?)
              ?.map((p) => (p as Map)['image_description'] ?? '')
              .toList(),
        },
        ready: false,
        priority: 2,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      Logger.error('Failed to parse story response: $e');
      return null;
    }
  }
}
