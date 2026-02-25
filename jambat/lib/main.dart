import 'dart:io';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'models/generation_config.dart';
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
import 'services/remote_config_service.dart';
import 'services/chat_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Default the whole app to portrait; storybook and vocab game override this
  // temporarily and always restore it in their dispose() methods.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize Firebase Remote Config for runtime configuration management
  final remoteConfigService = RemoteConfigService();
  try {
    await remoteConfigService.initialize();
    Logger.success('Firebase Remote Config initialized');
  } catch (e) {
    Logger.warning('Failed to initialize Remote Config, using defaults: $e');
  }

  final useEmulator = dotenv.env['USE_FIREBASE_EMULATOR'] == 'true';
  if (useEmulator) {
    String host = 'localhost';
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      host = '10.0.2.2'; // Android emulator -> host machine
    }
    Logger.info('Connecting to Firebase Emulators at $host...');
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    await FirebaseStorage.instance.useStorageEmulator(host, 9199);
  } else {
    Logger.info('Using production Firebase (kitahack2026-f585e)');
  }

  /// Required environment variables for AI generation:
  /// - GEMINI_API_KEY_1 through GEMINI_API_KEY_6: API keys for load balancing (KEY_1 required)
  ///
  /// To run with environment variables:
  /// flutter run --dart-define=GEMINI_API_KEY_1=your_key1 \
  ///              --dart-define=GEMINI_API_KEY_2=your_key2 \
  ///              --dart-define=GEMINI_API_KEY_3=your_key3

  // Helper: Load API key from environment with fallbacks
  String loadApiKey(String keyName) {
    // Try dart-define first
    String key = String.fromEnvironment(keyName, defaultValue: '');
    if (key.isNotEmpty) return key;

    // Try .env and platform environment
    key = dotenv.env[keyName] ?? Platform.environment[keyName] ?? '';
    return key;
  }

  // Load all API keys (1-6)
  final allApiKeys = <String>[];
  for (int i = 1; i <= 6; i++) {
    final key = loadApiKey('GEMINI_API_KEY_$i');
    if (key.isNotEmpty) {
      allApiKeys.add(key);
    }
  }

  // Fallback: Try legacy GEMINI_API_KEY name for backward compatibility
  if (allApiKeys.isEmpty) {
    String legacyKey = const String.fromEnvironment(
      'GEMINI_API_KEY',
      defaultValue: '',
    );
    if (legacyKey.isEmpty) {
      legacyKey =
          dotenv.env['GEMINI_API_KEY'] ??
          Platform.environment['GEMINI_API_KEY'] ??
          '';
    }
    if (legacyKey.isNotEmpty) {
      allApiKeys.add(legacyKey);
    }
  }

  // Final fallback if no keys configured
  if (allApiKeys.isEmpty) {
    allApiKeys.add('YOUR_API_KEY');
    Logger.warning(
      'No API keys found. Set GEMINI_API_KEY_1 with: flutter run --dart-define=GEMINI_API_KEY_1=your_key_here',
    );
  }

  // Load generation configuration from environment variables
  final generationConfig = GenerationConfig.fromEnvironment();
  Logger.info('Generation config: $generationConfig');

  runApp(
    MultiProvider(
      providers: [
        // Configuration
        Provider<GenerationConfig>(create: (_) => generationConfig),
        Provider<RemoteConfigService>(create: (_) => remoteConfigService),

        // Services
        Provider<FirestoreService>(create: (_) => FirestoreService()),
        Provider<GenerativeAIService>(
          create: (context) => allApiKeys.length > 1
              ? GenerativeAIService.withKeys(
                  apiKeys: allApiKeys,
                  imageApiKeys: allApiKeys,
                  remoteConfig: context.read<RemoteConfigService>(),
                )
              : GenerativeAIService(
                  apiKey: allApiKeys.first,
                  remoteConfig: context.read<RemoteConfigService>(),
                ),
        ),
        Provider<StorageService>(create: (_) => StorageService()),
        Provider<TextToSpeechService>(create: (_) => TextToSpeechService()),
        // ChatService with key rotation
        Provider<ChatService>(
          create: (_) => allApiKeys.length > 1
              ? ChatService.withKeys(apiKeys: allApiKeys)
              : ChatService(apiKey: allApiKeys.first),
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
            generationConfig: context.read<GenerationConfig>(),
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
