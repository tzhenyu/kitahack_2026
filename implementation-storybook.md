# Interactive Storybook Module - Implementation Guide

## Overview

The Interactive Storybook Module is a complete Flutter implementation that delivers AI-generated, personalized stories to children with text, images, and text-to-speech audio capabilities. This implementation follows the Jambat system architecture and integrates with the child workflow as defined in [flow.md](./flow.md).

## What Was Implemented

### Core Features
✅ **Text Generation** - AI-generated stories using Gemini API with JSON parsing
✅ **Rich UI** - Page-based navigation with smooth animations and transitions  
✅ **Audio Support** - TTS controls and progress tracking (MVP with placeholders)
✅ **Image Display** - Story illustrations with fallback handling
✅ **State Management** - ChangeNotifier-based ViewModel for reactive updates
✅ **Error Handling** - Comprehensive fallback system with hardcoded stories
✅ **Session Logging** - Engagement metrics and progress tracking
✅ **Mock Preferences** - JSON-based preference loading for testing

## Architecture & File Structure

```
lib/
├── models/
│   ├── story_model.dart           # Main story data model
│   ├── story_page.dart            # Individual page model
│   └── preferences.dart           # Extended child preferences with game settings
│
├── services/
│   ├── gemini_service.dart        # Gemini API integration (text, image, TTS)
│   ├── preference_service.dart    # Preference loading and defaults
│   └── [existing services...]
│
├── repositories/
│   ├── story_repository.dart              # Abstract repository interface
│   ├── firestore_story_repository.dart    # Firestore implementation
│   └── fallback_story_repository.dart     # Fallback stories for offline/errors
│
├── view_models/
│   └── storybook_view_model.dart  # UI state and business logic
│
├── screens/
│   └── storybook_screen.dart      # Main storybook UI screen
│
├── widgets/
│   ├── story_page_widget.dart     # Page rendering with animations
│   └── audio_player_widget.dart   # Audio playback controls
│
└── main.dart                       # Updated with new providers and routing
```

## Key Components

### 1. **StoryModel & StoryPage**
Models representing hierarchical story structure:
- `StoryModel`: Contains title, description, array of pages, metadata, priority
- `StoryPage`: Contains text, imageUrl, audioUrl, page number
- Both support Firestore serialization/deserialization

### 2. **GenerativeAIService**
HTTP-based Gemini API integration:
```dart
// Usage:
final service = GenerativeAIService(apiKey: 'YOUR_API_KEY');
final story = await service.generateStoryText(preferences, contextTag: 'restaurant');
final imageUrl = await service.generateStoryImage(description);
final audioUrl = await service.generateAudio(text);
```
- Uses REST API instead of SDK for flexibility
- Handles JSON parsing and error recovery
- Returns structured story data ready for Firestore

### 3. **StoryViewModel**
State management following MVVM pattern:
```dart
// Properties
currentStory          // Currently loaded story
currentPageIndex      // Current page in display
isLoading             // Loading state
errorMessage          // Error details
isPlaying             // Audio playback state
readingProgress       // 0-1 progress indicator

// Methods
loadStory()           // Fetch from buffer
generateNewStory()    // Generate via Gemini
nextPage() / previousPage()
playAudio() / pauseAudio()
finishStory()         // Save session and metrics
```

### 4. **StorybookScreen**
Main UI implementation:
- PageView for smooth page transitions
- ReadingProgress indicator at top
- AudioPlayerWidget for TTS controls
- Navigation buttons (Previous/Next)
- Exit dialog with session save
- Error states with retry logic

### 5. **Fallback System**
Graceful degradation when inference fails:
- `FallbackStoryRepository.createFallbackStory()` - Full 7-page story
- `FallbackStoryRepository.createEmergencyStory()` - 3-page quick story
- Automatic fallback on Gemini timeout or API errors
- Maintains user experience even offline

### 6. **Mock Preferences**
File-based preference system for testing:
```json
// assets/preferences.json
{
  "name": "Ali",
  "mother_tongue": "Malay",
  "values": ["Kindness", "Curiosity", "Courage"],
  "difficulty": "easy",
  "themes": ["animals", "adventures", "magic"],
  "content_type": "storybook"
}
```

## Setup Instructions

### 1. Get Gemini API Key
1. Visit [Google AI Studio](https://aistudio.google.com/app/apikey)
2. Create a new API key
3. Set environment variable: `export GEMINI_API_KEY='your_key_here'`

### 2. Install Dependencies
The following have been added to `pubspec.yaml`:
```yaml
dependencies:
  google_generative_ai: ^0.4.0    # For future SDK-based integration
  flutter_tts: ^0.14.0             # For system TTS if needed
  http: ^1.1.0                     # REST API calls
```

Run: `flutter pub get`

### 3. Enable Assets
`pubspec.yaml` now includes:
```yaml
flutter:
  assets:
    - assets/preferences.json
```

### 4. Routing Integration
Routes are automatically registered in `main.dart`:
```dart
/storybook?childId=<id>&sessionId=<sessionId>
```

### 5. Provider Setup
New providers in `main.dart`:
```dart
Provider<GenerativeAIService>()       // Gemini API service
Provider<StoryRepository>()           // Firestore + Gemini integration
ChangeNotifierProvider<StoryViewModel>()  // UI state
```

## Usage Flow

### From ChildHome
```dart
// Child taps a session in buffer
Navigator.pushNamed(
  context,
  '/storybook?childId=user123&sessionId=story456',
);

// StoryViewModel loads story:
// 1. Fetch from Firestore buffer
// 2. If not found, try to generate (if preferences available)
// 3. If generation fails, use fallback story
// 4. Display on screen with animations
```

### Data Flow
```
ChildHome (session list)
    ↓
StorybookScreen (load story)
    ↓
StoryViewModel (business logic)
    ↓
FirestoreStoryRepository (data layer)
    ├→ GenerativeAIService (generate content)
    ├→ FirestoreService (save to DB)
    └→ FallbackStoryRepository (fallback)
```

## Session Logging

When user finishes a story or exits:
```dart
await viewModel.finishStory(childId);
```

Saves to Firestore:
```
users/{uid}/game_logs/{logId}
├── story_id
├── engagement_score (0-100, based on pages read%)
├── duration_seconds
├── pages_read
├── session_type ("storybook")
└── created_at
```

## Error Handling & Fallbacks

### Scenario 1: Story Not in Buffer
→ Automatic fallback to hardcoded story with child's name

### Scenario 2: Gemini API Timeout
→ Use FallbackStoryRepository (no retry needed)
→ User sees generic but complete story

### Scenario 3: Network Error During Playback
→ UI shows "No audio available"
→ Story text continues to work
→ User can still navigate pages

### Scenario 4: Empty Buffer
→ Show "No stories available" message
→ Option to retry or return to child home

## Customization

### Changing Story Tone
Edit `_buildStoryPrompt()` in `gemini_service.dart`:
```dart
// Add to prompt:
- Child's name and interests from preferences
- Specific themes from preferences.themes
- Difficulty level customization
- Language selection from preferences.motherTongue
```

### Adding More Pages
Modify fallback stories:
```dart
// In fallback_story_repository.dart
pages: [
  StoryPage(...),  // Add more pages
  ...
]
```

### Customizing UI
- Colors: Change `Colors.deepPurple` throughout
- Animations: Modify `transitionDuration` in StoryPageWidget
- Font size: Adjust `.bodyLarge?.copyWith(fontSize: ...)`
- Layout: Modify column/row arrangements

## Testing

### Manual Testing Steps
1. **Load a story:**
   ```
   Navigate from ChildHome → Tap session → Storybook loads
   ```

2. **Test navigation:**
   ```
   Tap Next/Previous buttons → Verify smooth page transitions
   ```

3. **Test audio:**
   ```
   Tap play button → Verify audio controls respond
   ```

4. **Test error handling:**
   ```
   Disconnect network → Tap retry → See fallback story
   ```

5. **Test completion:**
   ```
   Read all pages → Tap "Finish Story" → Verify session log in Firestore
   ```

### Unit Testing (Future)
```dart
// Test ViewModel
viewModel.loadStory('child1', 'story1');
expect(viewModel.currentStory, isNotNull);
expect(viewModel.isLoading, isFalse);

// Test Repository
final story = await repository.fetchStoryFromBuffer('child1', 'story1');
expect(story?.pageCount, greaterThan(0));

// Test Gemini Service (mock HTTP)
final mockStory = await service.generateStoryText(preferences);
expect(mockStory?.pages, isNotEmpty);
```

## Future Enhancements

### Phase 2 (Medium Priority)
- [ ] Real Gemini image generation (currently placeholder)
- [ ] Google Cloud TTS integration (instead of placeholder audio)
- [ ] Real audio streaming vs. generate-then-play
- [ ] Drawing recognition (Draw & Guess game type)
- [ ] Puzzle/Quiz game types

### Phase 3 (Future)
- [ ] Content caching/offline support
- [ ] Background generation queue
- [ ] Dynamic difficulty adjustment based on engagement
- [ ] Parent customization dashboard
- [ ] Analytics and reporting improvements
- [ ] Multi-language full support
- [ ] Voice interaction (speech-to-text commands)

## Environment Variables

Set these before running:
```bash
export GEMINI_API_KEY='your_api_key'
# Optional logging level
export LOG_LEVEL='DEBUG'
```

Or in `main.dart` development:
```dart
const String.fromEnvironment('GEMINI_API_KEY', defaultValue: 'demo_key')
```

## Debugging

### Enable Verbose Logging
Logger outputs colorful ANSI formatted messages:
- **Blue**: [INFO]
- **Green**: [SUCCESS]
- **Orange**: [WARNING]
- **Red**: [ERROR]

### Firebase Emulator
Dev vs. Production:
```dart
// lib/main.dart - automatically configured
if (kDebugMode) {
  FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
}
```

### Common Issues

| Issue | Solution |
|-------|----------|
| "No JSON found in response" | Gemini returned non-JSON; check prompt format |
| "Story not found" | Buffer session doesn't exist; check session ID |
| Audio not playing | TTS API not configured; check audio URL |
| Images not loading | Placeholder URLs work; real image gen needed |
| Fallback stories always shown | Check Gemini API key and network |

## Files Modified/Created

### New Files (14)
- `lib/models/story_model.dart`
- `lib/models/story_page.dart`
- `lib/models/preferences.dart`
- `lib/services/gemini_service.dart`
- `lib/services/preference_service.dart`
- `lib/repositories/story_repository.dart`
- `lib/repositories/firestore_story_repository.dart`
- `lib/repositories/fallback_story_repository.dart`
- `lib/view_models/storybook_view_model.dart`
- `lib/screens/storybook_screen.dart`
- `lib/widgets/story_page_widget.dart`
- `lib/widgets/audio_player_widget.dart`
- `assets/preferences.json`
- `implementation-storybook.md` (this file)

### Modified Files (3)
- `lib/main.dart` - Added providers, imports, routing
- `lib/screens/child_home.dart` - Added navigation to storybook
- `pubspec.yaml` - Added assets, dependencies

## Architecture Alignment

✅ **Separation of Concerns**: UI (screens) → ViewModels → Repositories → Services
✅ **Dependency Injection**: Provider-based injection via MultiProvider
✅ **Unidirectional Data Flow**: Data flows UI → Repository → Firebase
✅ **Immutable Models**: Manual mapper pattern (Freezed could be added)
✅ **Error Handling**: Try-catch with graceful fallbacks
✅ **Repository Pattern**: Abstract interface with Firestore implementation

## Next Steps

1. **Set Gemini API Key**: Get key from Google AI Studio
2. **Run `flutter pub get`**: Install dependencies
3. **Test on emulator/device**: Navigate through storybook
4. **Monitor logs**: Check for any warnings or errors
5. **Iterate on UI**: Adjust colors, fonts, animations per design
6. **Implement real image/audio generation**: When APIs available
7. **Add game types**: Puzzle, Draw & Guess (different screens)

---

**Status**: ✅ Implementation Complete (MVP)
**Version**: 1.0.0
**Last Updated**: February 14, 2026
