import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show kDebugMode, kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'repositories/auth_repository.dart';
import 'repositories/firebase_auth_repository.dart';
import 'repositories/config_repository.dart';
import 'repositories/firestore_config_repository.dart';
import 'repositories/story_repository.dart';
import 'repositories/firestore_story_repository.dart';
import 'repositories/vocabulary_repository.dart';
import 'repositories/firestore_vocabulary_repository.dart';
import 'repositories/game_summary_repository.dart';
import 'repositories/firestore_game_summary_repository.dart';
import 'repositories/chat_repository.dart';
import 'view_models/login_view_model.dart';
import 'view_models/game_summary_view_model.dart';
import 'view_models/settings_view_model.dart';
import 'view_models/storybook_view_model.dart';
import 'view_models/vocabulary_game_view_model.dart';
import 'view_models/chat_view_model.dart';
import 'screens/login_screen.dart';
import 'screens/pin_screen.dart';
import 'screens/pin_setup_screen.dart';
import 'screens/parent_home.dart';
import 'screens/child_home.dart';
import 'screens/onboarding_screen.dart';
import 'screens/child_select.dart';
import 'screens/detach_screen.dart';
import 'screens/storybook_screen.dart';
import 'screens/vocabulary_game_screen.dart';
import 'services/logger_service.dart';
import 'services/gemini_service.dart';
import 'services/firestore_service.dart';
import 'services/storage_service.dart';
import 'services/text_to_speech_service.dart';
import 'services/vocabulary_difficulty_service.dart';
import 'services/chat_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kDebugMode) {
    String host = 'localhost';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      host = '10.0.2.2'; // Android emulator -> host machine
    }
    Logger.info('Connecting to Firebase Emulators at $host...');
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    await FirebaseStorage.instance.useStorageEmulator(host, 9199);
  }

  /// Required environment variables for AI content generation:
  /// - GEMINI_API_KEY: Main API key for text and audio generation
  /// - IMAGEN_API_KEY_1: First image generation API key (optional, uses main key if not provided)
  /// - IMAGEN_API_KEY_2: Second image generation API key (optional, uses main key if not provided)
  ///
  /// To run with environment variables:
  /// flutter run --dart-define=GEMINI_API_KEY=your_key \
  ///              --dart-define=IMAGEN_API_KEY_1=your_img_key1 \
  ///              --dart-define=IMAGEN_API_KEY_2=your_img_key2

  // Get API key from environment or build constant
  String apiKey = const String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );
  if (apiKey.isEmpty) {
    apiKey =
        dotenv.env['GEMINI_API_KEY'] ??
        Platform.environment['GEMINI_API_KEY'] ??
        'YOUR_API_KEY';
  }

  if (apiKey == 'YOUR_API_KEY') {
    Logger.warning(
      'GEMINI_API_KEY not set. Set it with: flutter run --dart-define=GEMINI_API_KEY=your_key_here',
    );
  }

  // Get image API keys (optional - defaults to main API key if not provided)
  String imageApiKey1 = const String.fromEnvironment(
    'IMAGEN_API_KEY_1',
    defaultValue: '',
  );
  if (imageApiKey1.isEmpty) {
    imageApiKey1 =
        dotenv.env['IMAGEN_API_KEY_1'] ??
        Platform.environment['IMAGEN_API_KEY_1'] ??
        '';
  }

  String imageApiKey2 = const String.fromEnvironment(
    'IMAGEN_API_KEY_2',
    defaultValue: '',
  );
  if (imageApiKey2.isEmpty) {
    imageApiKey2 =
        dotenv.env['IMAGEN_API_KEY_2'] ??
        Platform.environment['IMAGEN_API_KEY_2'] ??
        '';
  }

  // Get optional multiple chat API keys for key rotation
  // Set these with: --dart-define=CHAT_API_KEY_1=key1 --dart-define=CHAT_API_KEY_2=key2 --dart-define=CHAT_API_KEY_3=key3
  final chatApiKeys = <String>[];
  
  // Load up to 5 additional chat keys
  String chatKey1 = const String.fromEnvironment('CHAT_API_KEY_1', defaultValue: '');
  String chatKey2 = const String.fromEnvironment('CHAT_API_KEY_2', defaultValue: '');
  String chatKey3 = const String.fromEnvironment('CHAT_API_KEY_3', defaultValue: '');
  String chatKey4 = const String.fromEnvironment('CHAT_API_KEY_4', defaultValue: '');
  String chatKey5 = const String.fromEnvironment('CHAT_API_KEY_5', defaultValue: '');
  
  if (chatKey1.isNotEmpty) chatApiKeys.add(chatKey1);
  if (chatKey2.isNotEmpty) chatApiKeys.add(chatKey2);
  if (chatKey3.isNotEmpty) chatApiKeys.add(chatKey3);
  if (chatKey4.isNotEmpty) chatApiKeys.add(chatKey4);
  if (chatKey5.isNotEmpty) chatApiKeys.add(chatKey5);
  
  // Fallback: If no dedicated chat keys, use the main Gemini API key
  if (chatApiKeys.isEmpty) {
    chatApiKeys.add(apiKey);
  }

  // Log key setup status
  Logger.info('API Key Configuration:');
  Logger.info(
    '- GEMINI_API_KEY: ${apiKey != 'YOUR_API_KEY' ? 'SET' : 'NOT SET (using default)'}',
  );
  Logger.info(
    '- IMAGEN_API_KEY_1: ${imageApiKey1.isNotEmpty ? 'SET' : 'NOT SET (will use main key)'}',
  );
  Logger.info(
    '- IMAGEN_API_KEY_2: ${imageApiKey2.isNotEmpty ? 'SET' : 'NOT SET (will use main key)'}',
  );
  Logger.info(
    '- CHAT_API_KEYS: ${chatApiKeys.length} key(s) configured (rotation enabled)',
  );

  runApp(
    MultiProvider(
      providers: [
        // Services
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        Provider<GenerativeAIService>(
          create: (_) => GenerativeAIService(
            apiKey: apiKey,
            imageApiKeys: [
              if (imageApiKey1.isNotEmpty) imageApiKey1,
              if (imageApiKey2.isNotEmpty) imageApiKey2,
            ],
          ),
        ),
        Provider<StorageService>(create: (_) => StorageService()),
        Provider<TextToSpeechService>(create: (_) => TextToSpeechService()),
        // ChatService with key rotation support
        Provider<ChatService>(
          create: (_) => chatApiKeys.length > 1
              ? ChatService.withKeys(apiKeys: chatApiKeys)
              : ChatService(apiKey: chatApiKeys.first),
        ),

        // Repositories
        Provider<AuthRepository>(create: (_) => FirebaseAuthRepository()),
        Provider<ConfigRepository>(create: (_) => FirestoreConfigRepository()),
        Provider<StoryRepository>(
          create: (context) => FirestoreStoryRepository(
            genaiService: context.read<GenerativeAIService>(),
            firestoreService: context.read<FirestoreService>(),
            storageService: context.read<StorageService>(),
            firestore: FirebaseFirestore.instance,
          ),
        ),
        Provider<VocabularyRepository>(
          create: (_) => FirestoreVocabularyRepository(),
        ),
        Provider<GameSummaryRepository>(
          create: (context) => FirestoreGameSummaryRepository(
            geminiService: context.read<GenerativeAIService>(),
            vocabularyRepository: context.read<VocabularyRepository>(),
          ),
        ),
        Provider<ChatRepository>(
          create: (context) => GeminiChatRepository(
            chatService: context.read<ChatService>(),
            firestoreService: context.read<FirestoreService>(),
          ),
        ),

        // Domain Services
        Provider<VocabularyDifficultyService>(
          create: (context) => VocabularyDifficultyService(
            vocabularyRepository: context.read<VocabularyRepository>(),
          ),
        ),

        // ViewModels
        ChangeNotifierProvider<LoginViewModel>(
          create: (context) => LoginViewModel(
            authRepository: context.read<AuthRepository>(),
            configRepository: context.read<ConfigRepository>(),
          ),
        ),
        ChangeNotifierProvider<SettingsViewModel>(
          create: (context) => SettingsViewModel(
            authRepository: context.read<AuthRepository>(),
            configRepository: context.read<ConfigRepository>(),
          ),
        ),
        ChangeNotifierProvider<StoryViewModel>(
          create: (context) =>
              StoryViewModel(repository: context.read<StoryRepository>()),
        ),
        ChangeNotifierProvider<VocabularyGameViewModel>(
          create: (context) => VocabularyGameViewModel(
            vocabularyRepository: context.read<VocabularyRepository>(),
            storyRepository: context.read<StoryRepository>(),
            ttsService: context.read<TextToSpeechService>(),
          ),
        ),
        ChangeNotifierProvider<GameSummaryViewModel>(
          create: (context) => GameSummaryViewModel(
            repository: context.read<GameSummaryRepository>(),
          ),
        ),
        ChangeNotifierProvider<ChatViewModel>(
          create: (context) =>
              ChatViewModel(repository: context.read<ChatRepository>()),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Jambat',
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      initialRoute: '/',
      routes: {
        '/': (context) => const LoginScreen(),
        '/pin': (context) => const PinScreen(),
        '/pin_setup': (context) => const PinSetupScreen(),
        '/parent': (context) => const ParentHome(),
        '/child': (context) => const ChildHome(),
        '/onboarding': (context) => const OnboardingScreen(),
        '/select_child': (context) => const ChildSelect(),
        '/detach': (context) => const DetachScreen(),
      },
      onGenerateRoute: (settings) {
        // Handle dynamic routes with parameters
        if (settings.name?.startsWith('/storybook') == true) {
          final uri = Uri.parse(settings.name!);
          final parentUid = uri.queryParameters['parentUid'] ?? '';
          final childId = uri.queryParameters['childId'] ?? '';
          final sessionId = uri.queryParameters['sessionId'] ?? '';

          if (parentUid.isNotEmpty &&
              childId.isNotEmpty &&
              sessionId.isNotEmpty) {
            return MaterialPageRoute(
              builder: (context) => StorybookScreen(
                parentUid: parentUid,
                childId: childId,
                sessionId: sessionId,
              ),
            );
          }
        }

        if (settings.name?.startsWith('/vocabulary_game') == true) {
          final uri = Uri.parse(settings.name!);
          final parentUid = uri.queryParameters['parentUid'] ?? '';
          final childId = uri.queryParameters['childId'] ?? '';
          final sessionId = uri.queryParameters['sessionId'] ?? '';
          final difficultyStr = uri.queryParameters['difficulty'] ?? '2';
          final difficulty = int.tryParse(difficultyStr) ?? 2;

          if (parentUid.isNotEmpty &&
              childId.isNotEmpty &&
              sessionId.isNotEmpty) {
            return MaterialPageRoute(
              builder: (context) => VocabularyGameScreen(
                parentUid: parentUid,
                childId: childId,
                sessionId: sessionId,
                initialDifficultyLevel: difficulty,
              ),
            );
          }
        }

        return null;
      },
    );
  }
}
