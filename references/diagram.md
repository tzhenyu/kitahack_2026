
@startuml
set namespaceSeparator ::

class "jambat::models::child_profile.dart::ChildProfile" {
  +String? id
  +String name
  +DateTime? dob
  +String? avatarUrl
  +String? motherTongue
  +List<String>? values
  +Map<String, dynamic>? tripContext
  +DateTime? createdAt
  +bool? isActive
  +Map<String, dynamic> toMap()
  {static} -DateTime? _parseDateField()
}

class "jambat::models::preferences.dart::GamePreferences" {
  +String difficulty
  +List<String> themes
  +String contentType
  +int? preferredDurationMinutes
  +List<String>? favoritedTopics
  +Map<String, dynamic> toMap()
}

"jambat::models::child_profile.dart::ChildProfile" <|-- "jambat::models::preferences.dart::GamePreferences"

class "jambat::models::story_page.dart::StoryPage" {
  +int pageNumber
  +String text
  +String? imageUrl
  +String? audioUrl
  +DateTime? createdAt
  +Map<String, dynamic> toMap()
  {static} -DateTime? _parseDateField()
}

class "jambat::models::story_model.dart::StoryModel" {
  +String id
  +String title
  +String description
  +List<StoryPage> pages
  +String sessionType
  +Map<String, dynamic>? metadata
  +bool ready
  +int priority
  +DateTime? createdAt
  +DateTime? generatedAt
  +int pageCount
  +bool isEmpty
  +Map<String, dynamic> toMap()
  {static} -DateTime? _parseDateField()
}

class "jambat::models::app_config.dart::AppConfig" {
  +String? lastMode
  +DateTime? accountCreatedAt
  +bool? isNewUser
  +String? parentPin
  +Map<String, dynamic> toMap()
}

class "jambat::repositories::fallback_story_repository.dart::FallbackStoryRepository" {
  {static} +StoryModel createFallbackStory()
  {static} +StoryModel createEmergencyStory()
}

class "jambat::repositories::firebase_auth_repository.dart::FirebaseAuthRepository" {
  -AuthService _authService
  +User? currentUser
  +dynamic signInWithGoogle()
  +dynamic signOut()
}

"jambat::repositories::firebase_auth_repository.dart::FirebaseAuthRepository" o-- "jambat::services::auth_service.dart::AuthService"
"jambat::repositories::firebase_auth_repository.dart::FirebaseAuthRepository" o-- "firebase_auth::firebase_auth.dart::User"
"jambat::repositories::auth_repository.dart::AuthRepository" <|-- "jambat::repositories::firebase_auth_repository.dart::FirebaseAuthRepository"

abstract class "jambat::repositories::story_repository.dart::StoryRepository" {
  +dynamic fetchStoryFromBuffer()
  +dynamic generateNewStory()
  +dynamic cacheStory()
  +dynamic saveSessionLog()
  +dynamic listBufferStories()
  +dynamic getStory()
  +dynamic deleteStory()
  +dynamic fetchStoryHistory()
}

abstract class "jambat::repositories::auth_repository.dart::AuthRepository" {
  +User? currentUser
  +dynamic signInWithGoogle()
  +dynamic signOut()
}

"jambat::repositories::auth_repository.dart::AuthRepository" o-- "firebase_auth::firebase_auth.dart::User"

abstract class "jambat::repositories::config_repository.dart::ConfigRepository" {
  +dynamic getAppConfig()
  +dynamic setAppConfig()
}

class "jambat::repositories::firestore_config_repository.dart::FirestoreConfigRepository" {
  -FirestoreService _firestoreService
  +dynamic getAppConfig()
  +dynamic setAppConfig()
}

"jambat::repositories::firestore_config_repository.dart::FirestoreConfigRepository" o-- "jambat::services::firestore_service.dart::FirestoreService"
"jambat::repositories::config_repository.dart::ConfigRepository" <|-- "jambat::repositories::firestore_config_repository.dart::FirestoreConfigRepository"

class "jambat::repositories::firestore_story_repository.dart::FirestoreStoryRepository" {
  -GenerativeAIService _genaiService
  -StorageService _storageService
  -FirebaseFirestore _firestore
  +dynamic fetchStoryFromBuffer()
  +dynamic generateNewStory()
  +dynamic cacheStory()
  +dynamic saveSessionLog()
  +dynamic listBufferStories()
  +dynamic getStory()
  +dynamic deleteStory()
  +dynamic fetchStoryHistory()
  {static} +dynamic loadMockPreferences()
}

"jambat::repositories::firestore_story_repository.dart::FirestoreStoryRepository" o-- "jambat::services::gemini_service.dart::GenerativeAIService"
"jambat::repositories::firestore_story_repository.dart::FirestoreStoryRepository" o-- "jambat::services::storage_service.dart::StorageService"
"jambat::repositories::firestore_story_repository.dart::FirestoreStoryRepository" o-- "cloud_firestore::cloud_firestore.dart::FirebaseFirestore"
"jambat::repositories::story_repository.dart::StoryRepository" <|-- "jambat::repositories::firestore_story_repository.dart::FirestoreStoryRepository"

class "jambat::view_models::settings_view_model.dart::SettingsViewModel" {
  +AuthRepository authRepository
  +ConfigRepository configRepository
  -PinService _pinService
  -bool _isLoading
  -String? _errorMessage
  +bool isLoading
  +String? errorMessage
  -void _setLoading()
  +dynamic validatePin()
  +dynamic setupPin()
  -dynamic _updateLastMode()
  +dynamic switchToChildMode()
  +dynamic hasPin()
}

"jambat::view_models::settings_view_model.dart::SettingsViewModel" o-- "jambat::repositories::auth_repository.dart::AuthRepository"
"jambat::view_models::settings_view_model.dart::SettingsViewModel" o-- "jambat::repositories::config_repository.dart::ConfigRepository"
"jambat::view_models::settings_view_model.dart::SettingsViewModel" o-- "jambat::services::pin_service.dart::PinService"
"flutter::src::foundation::change_notifier.dart::ChangeNotifier" <|-- "jambat::view_models::settings_view_model.dart::SettingsViewModel"

class "jambat::view_models::login_view_model.dart::LoginViewModel" {
  +AuthRepository authRepository
  +ConfigRepository configRepository
  -bool _isLoading
  -String? _errorMessage
  +bool isLoading
  +String? errorMessage
  -void _checkInitialState()
  +void setLoading()
  -void _setLoading()
  +dynamic signInWithGoogle()
  -dynamic _handlePostLogin()
  +dynamic getNextRoute()
  +dynamic signOut()
}

"jambat::view_models::login_view_model.dart::LoginViewModel" o-- "jambat::repositories::auth_repository.dart::AuthRepository"
"jambat::view_models::login_view_model.dart::LoginViewModel" o-- "jambat::repositories::config_repository.dart::ConfigRepository"
"flutter::src::foundation::change_notifier.dart::ChangeNotifier" <|-- "jambat::view_models::login_view_model.dart::LoginViewModel"

class "jambat::view_models::storybook_view_model.dart::StoryViewModel" {
  -StoryRepository _repository
  -AudioPlayer _audioPlayer
  -StoryModel? _currentStory
  -int _currentPageIndex
  -bool _isLoading
  -String? _errorMessage
  -bool _isPlaying
  -double _audioProgress
  -int _startTime
  +StoryModel? currentStory
  +int currentPageIndex
  +bool isLoading
  +String? errorMessage
  +bool isPlaying
  +double audioProgress
  +int sessionDuration
  +StoryPage? currentPage
  +int totalPages
  +bool hasNextPage
  +bool hasPreviousPage
  +double readingProgress
  -void _setupAudioListeners()
  +dynamic loadStory()
  +dynamic generateNewStory()
  +void nextPage()
  +void previousPage()
  +void goToPage()
  +dynamic toggleAudioPlayback()
  +dynamic playAudio()
  +dynamic pauseAudio()
  +void updateAudioProgress()
  +dynamic finishStory()
  -void _resetSession()
  +void dispose()
  -void _setLoading()
  -void _setError()
  -void _clearError()
}

"jambat::view_models::storybook_view_model.dart::StoryViewModel" o-- "jambat::repositories::story_repository.dart::StoryRepository"
"jambat::view_models::storybook_view_model.dart::StoryViewModel" o-- "just_audio::just_audio.dart::AudioPlayer"
"jambat::view_models::storybook_view_model.dart::StoryViewModel" o-- "jambat::models::story_model.dart::StoryModel"
"jambat::view_models::storybook_view_model.dart::StoryViewModel" o-- "jambat::models::story_page.dart::StoryPage"
"flutter::src::foundation::change_notifier.dart::ChangeNotifier" <|-- "jambat::view_models::storybook_view_model.dart::StoryViewModel"

class "jambat::screens::detach_screen.dart::DetachScreen" {
  +Widget build()
}

"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::screens::detach_screen.dart::DetachScreen"

class "jambat::screens::pin_setup_screen.dart::PinSetupScreen" {
  +State<PinSetupScreen> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::pin_setup_screen.dart::PinSetupScreen"

class "jambat::screens::pin_setup_screen.dart::_PinSetupScreenState" {
  -TextEditingController _pinController
  -TextEditingController _confirmController
  -String _message
  -dynamic _savePin()
  +Widget build()
}

"jambat::screens::pin_setup_screen.dart::_PinSetupScreenState" o-- "flutter::src::widgets::editable_text.dart::TextEditingController"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::pin_setup_screen.dart::_PinSetupScreenState"

class "jambat::screens::storybook_screen.dart::StorybookScreen" {
  +String parentUid
  +String childId
  +String sessionId
  +bool autoGenerateIfMissing
  +State<StorybookScreen> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::storybook_screen.dart::StorybookScreen"

class "jambat::screens::storybook_screen.dart::_StorybookScreenState" {
  -PageController _pageController
  +void initState()
  -void _loadStory()
  +void dispose()
  +Widget build()
  -void _showExitDialog()
}

"jambat::screens::storybook_screen.dart::_StorybookScreenState" o-- "flutter::src::widgets::page_view.dart::PageController"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::storybook_screen.dart::_StorybookScreenState"

class "jambat::screens::storybook_screen.dart::_StoryContent" {
  +StoryViewModel viewModel
  +PageController pageController
  +String childId
  +Widget build()
}

"jambat::screens::storybook_screen.dart::_StoryContent" o-- "jambat::view_models::storybook_view_model.dart::StoryViewModel"
"jambat::screens::storybook_screen.dart::_StoryContent" o-- "flutter::src::widgets::page_view.dart::PageController"
"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::screens::storybook_screen.dart::_StoryContent"

class "jambat::screens::storybook_screen.dart::_LoadingScreen" {
  +Widget build()
}

"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::screens::storybook_screen.dart::_LoadingScreen"

class "jambat::screens::storybook_screen.dart::_ErrorScreen" {
  +String message
  +void Function() onRetry
  +bool isFallback
  +Widget build()
}

"jambat::screens::storybook_screen.dart::_ErrorScreen" o-- "dart::ui::void Function()"
"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::screens::storybook_screen.dart::_ErrorScreen"

class "jambat::screens::storybook_screen.dart::_EmptyScreen" {
  +Widget build()
}

"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::screens::storybook_screen.dart::_EmptyScreen"

class "jambat::screens::child_select.dart::ChildSelect" {
  +State<ChildSelect> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::child_select.dart::ChildSelect"

class "jambat::screens::child_select.dart::_ChildSelectState" {
  -FirestoreService _fs
  -AuthService _auth
  -bool _loading
  -List<ChildProfile> _children
  +void initState()
  -dynamic _loadChildren()
  +Widget build()
}

"jambat::screens::child_select.dart::_ChildSelectState" o-- "jambat::services::firestore_service.dart::FirestoreService"
"jambat::screens::child_select.dart::_ChildSelectState" o-- "jambat::services::auth_service.dart::AuthService"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::child_select.dart::_ChildSelectState"

class "jambat::screens::pin_screen.dart::PinScreen" {
  +State<PinScreen> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::pin_screen.dart::PinScreen"

class "jambat::screens::pin_screen.dart::_PinScreenState" {
  -TextEditingController _controller
  -dynamic _validate()
  +Widget build()
}

"jambat::screens::pin_screen.dart::_PinScreenState" o-- "flutter::src::widgets::editable_text.dart::TextEditingController"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::pin_screen.dart::_PinScreenState"

class "jambat::screens::child_home.dart::ChildHome" {
  +State<ChildHome> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::child_home.dart::ChildHome"

class "jambat::screens::child_home.dart::_ChildHomeState" {
  -FirestoreService _fs
  -AuthService _auth
  -bool _loading
  -String? _childId
  -List<Map<String, dynamic>> _sessions
  +void didChangeDependencies()
  -dynamic _persistChildMode()
  -dynamic _generateStory()
  -dynamic _loadSessions()
  +Widget build()
}

"jambat::screens::child_home.dart::_ChildHomeState" o-- "jambat::services::firestore_service.dart::FirestoreService"
"jambat::screens::child_home.dart::_ChildHomeState" o-- "jambat::services::auth_service.dart::AuthService"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::child_home.dart::_ChildHomeState"

class "jambat::screens::onboarding_screen.dart::OnboardingScreen" {
  +State<OnboardingScreen> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::onboarding_screen.dart::OnboardingScreen"

class "jambat::screens::onboarding_screen.dart::_OnboardingScreenState" {
  -TextEditingController _nameCtrl
  -TextEditingController _dobCtrl
  -TextEditingController _motherTongueCtrl
  -TextEditingController _valuesCtrl
  -FirestoreService _fs
  -AuthService _auth
  -bool _saving
  -dynamic _createChild()
  +Widget build()
}

"jambat::screens::onboarding_screen.dart::_OnboardingScreenState" o-- "flutter::src::widgets::editable_text.dart::TextEditingController"
"jambat::screens::onboarding_screen.dart::_OnboardingScreenState" o-- "jambat::services::firestore_service.dart::FirestoreService"
"jambat::screens::onboarding_screen.dart::_OnboardingScreenState" o-- "jambat::services::auth_service.dart::AuthService"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::onboarding_screen.dart::_OnboardingScreenState"

class "jambat::screens::parent_home.dart::ParentHome" {
  +Widget build()
}

"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::screens::parent_home.dart::ParentHome"

class "jambat::screens::login_screen.dart::LoginScreen" {
  +State<LoginScreen> createState()
}

"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::screens::login_screen.dart::LoginScreen"

class "jambat::screens::login_screen.dart::_LoginScreenState" {
  +void initState()
  -void _onSignInSuccess()
  -void _signInWithGoogle()
  +Widget build()
}

"flutter::src::widgets::framework.dart::State" <|-- "jambat::screens::login_screen.dart::_LoginScreenState"

class "jambat::firebase_options.dart::DefaultFirebaseOptions" {
  {static} +FirebaseOptions web
  {static} +FirebaseOptions android
  {static} +FirebaseOptions ios
  {static} +FirebaseOptions macos
  {static} +FirebaseOptions windows
  {static} +FirebaseOptions currentPlatform
}

"jambat::firebase_options.dart::DefaultFirebaseOptions" o-- "firebase_core_platform_interface::firebase_core_platform_interface.dart::FirebaseOptions"

class "jambat::widgets::story_page_widget.dart::StoryPageWidget" {
  +StoryPage page
  +bool isActive
  +Duration transitionDuration
  +void Function()? onPageTransitionComplete
  +State<StoryPageWidget> createState()
}

"jambat::widgets::story_page_widget.dart::StoryPageWidget" o-- "jambat::models::story_page.dart::StoryPage"
"jambat::widgets::story_page_widget.dart::StoryPageWidget" o-- "dart::ui::void Function()"
"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::widgets::story_page_widget.dart::StoryPageWidget"

class "jambat::widgets::story_page_widget.dart::_StoryPageWidgetState" {
  -AnimationController _animationController
  -Animation<double> _fadeAnimation
  -Animation<Offset> _slideAnimation
  +void initState()
  -void _initializeAnimations()
  +void didUpdateWidget()
  +void dispose()
  +Widget build()
}

"jambat::widgets::story_page_widget.dart::_StoryPageWidgetState" o-- "flutter::src::animation::animation_controller.dart::AnimationController"
"jambat::widgets::story_page_widget.dart::_StoryPageWidgetState" o-- "flutter::src::animation::animation.dart::Animation<double>"
"jambat::widgets::story_page_widget.dart::_StoryPageWidgetState" o-- "flutter::src::animation::animation.dart::Animation<Offset>"
"flutter::src::widgets::framework.dart::State" <|-- "jambat::widgets::story_page_widget.dart::_StoryPageWidgetState"
"flutter::src::widgets::ticker_provider.dart::SingleTickerProviderStateMixin" <|-- "jambat::widgets::story_page_widget.dart::_StoryPageWidgetState"

class "jambat::widgets::story_page_widget.dart::PageIndicator" {
  +int currentPage
  +int totalPages
  +Color activeColor
  +Color inactiveColor
  +Widget build()
}

"jambat::widgets::story_page_widget.dart::PageIndicator" o-- "dart::ui::Color"
"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::widgets::story_page_widget.dart::PageIndicator"

class "jambat::widgets::story_page_widget.dart::ReadingProgress" {
  +double progress
  +int currentPage
  +int totalPages
  +Widget build()
}

"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::widgets::story_page_widget.dart::ReadingProgress"

class "jambat::widgets::audio_player_widget.dart::AudioPlayerWidget" {
  +String? audioUrl
  +bool isPlaying
  +double progress
  +void Function()? onPlayPressed
  +void Function()? onPausePressed
  +dynamic Function(double)? onProgressChanged
  +State<AudioPlayerWidget> createState()
}

"jambat::widgets::audio_player_widget.dart::AudioPlayerWidget" o-- "dart::ui::void Function()"
"jambat::widgets::audio_player_widget.dart::AudioPlayerWidget" o-- "null::dynamic Function(double)"
"flutter::src::widgets::framework.dart::StatefulWidget" <|-- "jambat::widgets::audio_player_widget.dart::AudioPlayerWidget"

class "jambat::widgets::audio_player_widget.dart::_AudioPlayerWidgetState" {
  +Widget build()
  -String _formatDuration()
}

"flutter::src::widgets::framework.dart::State" <|-- "jambat::widgets::audio_player_widget.dart::_AudioPlayerWidgetState"

class "jambat::widgets::audio_player_widget.dart::InlineAudioPlayer" {
  +bool isAvailable
  +bool isPlaying
  +void Function()? onToggle
  +Widget build()
}

"jambat::widgets::audio_player_widget.dart::InlineAudioPlayer" o-- "dart::ui::void Function()"
"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::widgets::audio_player_widget.dart::InlineAudioPlayer"

class "jambat::main.dart::MyApp" {
  +Widget build()
}

"flutter::src::widgets::framework.dart::StatelessWidget" <|-- "jambat::main.dart::MyApp"

class "jambat::services::firestore_service.dart::FirestoreService" {
  -FirebaseFirestore _db
  +dynamic getAppConfig()
  +dynamic setAppConfig()
  +dynamic createChildProfile()
  +dynamic generateInitialBuffer()
  +dynamic saveSessionLog()
  +dynamic listChildren()
  +dynamic fetchBufferSessions()
}

"jambat::services::firestore_service.dart::FirestoreService" o-- "cloud_firestore::cloud_firestore.dart::FirebaseFirestore"

class "jambat::services::auth_service.dart::AuthService" {
  -FirebaseAuth _auth
  +User? currentUser
  +dynamic signInWithGoogle()
  +dynamic signOut()
}

"jambat::services::auth_service.dart::AuthService" o-- "firebase_auth::firebase_auth.dart::FirebaseAuth"
"jambat::services::auth_service.dart::AuthService" o-- "firebase_auth::firebase_auth.dart::User"

class "jambat::services::pin_service.dart::PinService" {
  {static} -String _key
  -FlutterSecureStorage _storage
  +String createHash()
  -String _hash()
  +dynamic setPin()
  +dynamic validatePin()
  +dynamic hasPin()
  +dynamic getStoredHash()
  +dynamic deletePin()
}

"jambat::services::pin_service.dart::PinService" o-- "flutter_secure_storage::flutter_secure_storage.dart::FlutterSecureStorage"

class "jambat::services::preference_service.dart::PreferenceService" {
  {static} +dynamic loadMockPreferences()
  {static} +GamePreferences createDefaultPreferences()
  {static} +GamePreferences mergePreferences()
}

class "jambat::services::storage_service.dart::StorageService" {
  -FirebaseStorage _storage
  +dynamic uploadImage()
  {static} +String? extractBase64FromDataUrl()
}

"jambat::services::storage_service.dart::StorageService" o-- "firebase_storage::firebase_storage.dart::FirebaseStorage"

class "jambat::services::logger_service.dart::Logger" {
  {static} +void info()
  {static} +void success()
  {static} +void warning()
  {static} +void error()
}

class "jambat::services::gemini_service.dart::GenerativeAIService" {
  -String _apiKey
  {static} -String _geminiApiUrl
  +dynamic generateStoryText()
  +dynamic generateStoryImage()
  +dynamic generateAudio()
  -dynamic _ensureAuthenticated()
  -Uint8List _wrapPcmInWav()
  -String _buildStoryPrompt()
  -StoryModel? _parseStoryResponse()
}


@enduml
