# Implementation Plan: Outline-First Parallel Story Generation

**Architecture**: Character consistency via outline templates + 2 image API keys for parallel generation

**Expected Performance**: 60-70% faster (50-65s vs 90-180s current)

**Character Consistency**: 70-85% via template approach

---

## Phase 1: Create New Data Models (3 files)

### 1.1 Create `lib/models/character_description.dart`

**Purpose**: Store character details for visual consistency across all images

**Fields**:
- `String name` - Character's name (e.g., "Ali", "Wise Owl")
- `String appearance` - Detailed physical description (skin tone, hair, clothing, distinguishing features)
- `String personality` - Character traits (e.g., "curious, brave, kind")
- `String role` - Story role ("protagonist", "mentor", "antagonist", "sidekick")
- `String visualReference` - Art style notes (e.g., "children's book style, friendly expression")

**Methods**:
```dart
String toPromptText() 
  // Returns formatted string for image prompts
  // Format: "{name}: {appearance}, {visualReference}"
  
Map<String, dynamic> toMap()
  // Firestore serialization
  
factory CharacterDescription.fromMap(Map<String, dynamic> map)
  // Firestore deserialization
```

**Example Data**:
```dart
CharacterDescription(
  name: "Ali",
  appearance: "7-year-old boy with brown skin, big brown eyes, short curly black hair, wearing red polo shirt and blue shorts with white sneakers",
  personality: "curious, brave, kind, loves asking questions",
  role: "protagonist",
  visualReference: "children's book illustration style, warm colors, friendly expression",
)
```

---

### 1.2 Create `lib/models/outline_page.dart`

**Purpose**: Store page-level structure before narrative expansion

**Fields**:
- `int pageNumber` - Page number (1-indexed)
- `String summary` - Brief plot summary for this page (15-30 words)
- `String imageDescription` - Scene description for image generation
- `String sceneContext` - Additional context (location, time of day, mood)

**Methods**:
```dart
Map<String, dynamic> toMap()
  // Firestore serialization
  
factory OutlinePage.fromMap(Map<String, dynamic> map)
  // Firestore deserialization
```

**Example Data**:
```dart
OutlinePage(
  pageNumber: 1,
  summary: "Ali discovers a mysterious glowing door in the garden at sunset",
  imageDescription: "Young boy standing in front of ornate wooden door with golden glow, surrounded by flowers, warm sunset lighting",
  sceneContext: "Garden at Ali's home, early evening, sense of wonder and discovery",
)
```

---

### 1.3 Create `lib/models/story_outline.dart`

**Purpose**: Master template for entire story generation, ensures consistency

**Fields**:
- `String id` - Unique identifier
- `String title` - Story title
- `String description` - One-sentence story summary
- `List<OutlinePage> pages` - 5-8 page outlines
- `List<CharacterDescription> characters` - All characters with descriptions
- `String artStyleInstruction` - Art style for all images (e.g., "watercolor children's book")
- `String colorPalette` - Color scheme (e.g., "warm browns, sky blue, forest green")
- `int visualSeed` - Seed for deterministic image generation
- `DateTime createdAt` - Creation timestamp

**Methods**:
```dart
String toSummaryText()
  // Returns concatenated page summaries for audio generation
  // Format: "Page 1: {summary}. Page 2: {summary}. ..."
  
Map<String, dynamic> toMap()
  // Firestore serialization including nested objects
  
factory StoryOutline.fromMap(Map<String, dynamic> map, String id)
  // Firestore deserialization
```

**Usage**:
- Character descriptions passed to ALL image generation prompts
- Summary text used for audio generation (parallel with narrative)
- Visual seed ensures style consistency across batches
- Stored in final StoryModel for future reference

---

## Phase 2: Update Existing Models (1 file)

### 2.1 Modify `lib/models/story_model.dart`

**Add Field**:
```dart
final StoryOutline? outline;
```

**Update Constructor**:
```dart
StoryModel({
  // ... existing parameters ...
  this.outline, // NEW - optional for backward compatibility
})
```

**Update `toMap()`**:
```dart
Map<String, dynamic> toMap() => {
  // ... existing fields ...
  if (outline != null) 'outline': outline!.toMap(), // NEW
};
```

**Update `fromMap()`**:
```dart
factory StoryModel.fromMap(Map<String, dynamic> map, String id) {
  // ... existing code ...
  
  // NEW: Deserialize outline if present
  StoryOutline? outline;
  if (map['outline'] != null) {
    outline = StoryOutline.fromMap(
      map['outline'] as Map<String, dynamic>,
      '${id}_outline',
    );
  }
  
  return StoryModel(
    // ... existing fields ...
    outline: outline, // NEW
  );
}
```

**Purpose**: Link outline to final story for character continuity and future regeneration

---

## Phase 3: Update GenerativeAIService (1 file)

### 3.1 Modify `lib/services/gemini_service.dart`

#### 3.1.1 Constructor Changes

**Current**:
```dart
class GenerativeAIService {
  final String _apiKey;
  
  GenerativeAIService({required String apiKey}) : _apiKey = apiKey;
}
```

**New**:
```dart
class GenerativeAIService {
  final String _apiKey;
  final List<String> _imageApiKeys; // NEW
  
  GenerativeAIService({
    required String apiKey,
    List<String>? imageApiKeys, // NEW - optional, defaults to main key
  }) : _apiKey = apiKey,
       _imageApiKeys = imageApiKeys ?? [apiKey]; // Fallback to main key
}
```

---

#### 3.1.2 New Method: `generateStoryOutline()`

**Signature**:
```dart
Future<StoryOutline?> generateStoryOutline(
  GamePreferences preferences, {
  String? contextTag,
})
```

**Implementation Steps**:
1. Log start with `Logger.info('Generating story outline for ${preferences.name}...')`
2. Build outline prompt using `_buildOutlinePrompt()`
3. Call Gemini API (gemini-2.5-flash-lite) with outline prompt
4. Parse JSON response into StoryOutline object
5. Generate random visualSeed (e.g., `Random().nextInt(999999)`)
6. Log success with character count
7. Return StoryOutline or null on error

**Prompt Structure** (via `_buildOutlinePrompt()`):
```
You are a creative children's story architect. Create a story outline for ${preferences.name}.

REQUIREMENTS:
- Language: ${preferences.motherTongue}
- Themes: ${preferences.themes.join(', ')}
- Values: ${preferences.values?.join(', ')}
- Difficulty: ${preferences.difficulty}
- Pages: 5-8 pages

RESPONSE FORMAT (MUST be valid JSON):
{
  "title": "Story Title",
  "description": "One sentence summary",
  "art_style_instruction": "Watercolor children's book illustration, bright colors, soft edges",
  "color_palette": "warm browns, sky blue, forest green, sunset orange",
  "characters": [
    {
      "name": "Character Name",
      "appearance": "Detailed physical description including age, skin tone, hair, clothing, features",
      "personality": "Key personality traits",
      "role": "protagonist/mentor/sidekick/antagonist",
      "visual_reference": "Art style notes"
    }
  ],
  "pages": [
    {
      "page_number": 1,
      "summary": "Brief plot summary (15-30 words)",
      "image_description": "Detailed scene description for image generation",
      "scene_context": "Location, time, mood"
    }
  ]
}

CRITICAL: Describe character appearance with EXTREME DETAIL for visual consistency.
```

**Returns**: `StoryOutline?` (null on error)

---

#### 3.1.3 New Method: `generateStoryNarrative()`

**Signature**:
```dart
Future<StoryModel?> generateStoryNarrative(
  StoryOutline outline,
  GamePreferences preferences,
)
```

**Implementation Steps**:
1. Log start with character descriptions used
2. Build narrative prompt using `_buildNarrativePrompt()`
3. Call Gemini API (gemini-2.5-flash-lite) with outline + character context
4. Parse JSON response into StoryModel
5. Each page gets full 50-100 word narrative
6. Log success
7. Return StoryModel or null on error

**Prompt Structure** (via `_buildNarrativePrompt()`):
```
Expand this story outline into full narrative text.

OUTLINE:
Title: ${outline.title}
Description: ${outline.description}

CHARACTERS (maintain these exactly):
${outline.characters.map((c) => '${c.name}: ${c.appearance}, ${c.personality}').join('\n')}

PAGES TO EXPAND:
${outline.pages.map((p) => 'Page ${p.pageNumber}: ${p.summary}').join('\n')}

INSTRUCTIONS:
1. Expand each page summary to 50-100 words of engaging narrative
2. Use character names and traits consistently
3. Language: ${preferences.motherTongue}
4. Keep age-appropriate and fun

RESPONSE FORMAT (MUST be valid JSON):
{
  "pages": [
    {
      "page_number": 1,
      "text": "Full narrative text (50-100 words)..."
    }
  ]
}
```

**Returns**: `StoryModel?` with full narrative text

---

#### 3.1.4 New Method: `generateStoryImagesParallel()`

**Signature**:
```dart
Future<List<String?>> generateStoryImagesParallel(
  StoryOutline outline,
)
```

**Implementation Steps**:
1. Extract image descriptions in order: `outline.pages.map((p) => p.imageDescription).toList()`
2. Validate page order: `assert(outline.pages[i].pageNumber == i + 1)`
3. Split into 2 batches:
   - Batch 1: `descriptions.sublist(0, midpoint)` → pages 1-4
   - Batch 2: `descriptions.sublist(midpoint)` → pages 5-8
4. Log batch assignments
5. Generate batches in parallel using `Future.wait([batch1Future, batch2Future])`
6. Combine results: `[...batch1Results, ...batch2Results]`
7. Validate result count matches input
8. Log success with count
9. Return ordered list of base64 images

**Key Logic**:
```dart
final midpoint = (descriptions.length / 2).ceil();
final results = await Future.wait([
  _generateImageBatch(
    descriptions.sublist(0, midpoint),
    _imageApiKeys[0],
    startPageNumber: 1,
    batchName: 'Batch 1',
  ),
  _generateImageBatch(
    descriptions.sublist(midpoint),
    _imageApiKeys[1],
    startPageNumber: midpoint + 1,
    batchName: 'Batch 2',
  ),
]);
return [...results[0], ...results[1]]; // Preserve order
```

**Returns**: `List<String?>` (8 base64 images in page order, null on individual failures)

---

#### 3.1.5 New Private Method: `_generateImageBatch()`

**Signature**:
```dart
Future<List<String?>> _generateImageBatch(
  List<String> descriptions,
  String apiKey,
  {required int startPageNumber, required String batchName},
)
```

**Implementation Steps**:
1. Log batch start
2. Loop through descriptions **sequentially** (to preserve order):
   ```dart
   for (int i = 0; i < descriptions.length; i++) {
     final pageNumber = startPageNumber + i;
     try {
       final imageData = await _generateSingleImage(
         descriptions[i],
         apiKey,
         outline,
         pageNumber,
       );
       results.add(imageData);
     } catch (e) {
       Logger.error('$batchName: Page $pageNumber failed: $e');
       results.add(null); // Maintain position even on failure
     }
   }
   ```
3. Log batch complete
4. Return results

**Critical**: Sequential processing within batch ensures index order is preserved

**Returns**: `List<String?>` (batch results in order)

---

#### 3.1.6 New Private Method: `_buildConsistentImagePrompt()`

**Signature**:
```dart
String _buildConsistentImagePrompt(
  String sceneDescription,
  StoryOutline outline,
  int pageNumber,
)
```

**Implementation**:
```dart
final characterBlock = outline.characters
    .map((c) => '${c.name}: ${c.appearance}')
    .join('\n');

return '''
${outline.artStyleInstruction}

MAINTAIN THESE CHARACTERS EXACTLY (same appearance in every image):
$characterBlock

COLOR PALETTE: ${outline.colorPalette}

SCENE (Page $pageNumber): $sceneDescription

VISUAL SEED: ${outline.visualSeed}

INSTRUCTIONS: 
- Keep character appearances IDENTICAL across all scenes
- Use consistent art style and color palette
- High quality children's illustration
- No text in image
- 16:9 aspect ratio
''';
```

**Purpose**: Ensures every image uses identical character descriptions and style instructions

**Returns**: `String` (formatted prompt for Imagen API)

---

#### 3.1.7 Update `generateAudio()` for Sequential Execution

**Important**: This method should ONLY be called AFTER narrative generation completes.

**Usage**:
- Accept full narrative text (NOT outline summaries)
- Generate one audio file per page with the full page text
- Called sequentially after narrative is ready
- See `generateAudioForStory()` in section 3.1.8

**Note**: This ensures TTS narration matches the actual story text, not summaries

---

#### 3.1.8 New Method: `generateAudioForStory()`

**Signature**:
```dart
Future<StoryModel?> generateAudioForStory(
  StoryModel story,
  String storyId,
)
```

**Purpose**: Generate audio for all pages sequentially using full narrative text

**Implementation Steps**:
1. Log start with page count
2. Loop through story.pages sequentially (NOT in parallel)
3. For each page, call `generateAudio(page.text, storyId: storyId, pageNumber: pageNumber)`
4. Update page with audioUrl
5. Handle errors gracefully (continue to next page)
6. Return updated story with all audioUrls populated

**Returns**: `StoryModel?` with audioUrl populated for each page

---

#### 3.1.9 New Method: `generateStoryWithAudio()`

**Signature**:
```dart
Future<StoryModel?> generateStoryWithAudio(
  GamePreferences preferences, {
  String? contextTag,
})
```

**Purpose**: Orchestrate the complete sequential flow

**Implementation Steps**:
1. Call `generateStoryText()` and wait for completion
2. Then call `generateAudioForStory()` with the completed story
3. Return final story with text and audio

**Returns**: `StoryModel?` with both text and audio populated

---

#### 3.1.10 New Private Method: `_buildOutlinePrompt()`

Covered in section 3.1.2 above.

---

#### 3.1.11 New Private Method: `_buildNarrativePrompt()`

Covered in section 3.1.3 above.

---

## Phase 4: Update Repository Layer (1 file)

### 4.1 Modify `lib/repositories/firestore_story_repository.dart`

#### 4.1.1 Update Constructor

**Current**:
```dart
FirestoreStoryRepository({
  required GenerativeAIService genaiService,
  required FirestoreService firestoreService,
  StorageService? storageService,
  FirebaseFirestore? firestore,
})
```

**Change**: Pass image API keys when constructing GenerativeAIService in main.dart (no constructor change needed here)

---

#### 4.1.2 Completely Refactor `generateNewStory()` Method

**New Implementation Flow**:

```dart
@override
Future<StoryModel?> generateNewStory(
  GamePreferences preferences, {
  String? contextTag,
}) async {
  try {
    Logger.info('Generating new story for child: ${preferences.name}');
    
    if (preferences.id == null) {
      Logger.error('Child ID is null');
      return null;
    }

    // ============================================
    // PHASE 1: OUTLINE GENERATION (Sequential ~10s)
    // ============================================
    Logger.info('Phase 1: Creating story structure...');
    
    final outline = await _genaiService.generateStoryOutline(
      preferences,
      contextTag: contextTag,
    );
    
    if (outline == null) {
      Logger.warning('Outline generation failed, using fallback');
      return FallbackStoryRepository.createFallbackStory(preferences);
    }
    
    Logger.success('Outline created with ${outline.characters.length} characters');
    
    // ============================================
    // PHASE 2: PARALLEL NARRATIVE & IMAGE (~40s)
    // ============================================
    Logger.info('Phase 2: Generating narrative and images in parallel...');
    
    final results = await Future.wait([
      // Task 1: Narrative expansion
      _genaiService.generateStoryNarrative(outline, preferences),
      
      // Task 2: Image generation (split across 2 keys)
      _genaiService.generateStoryImagesParallel(outline),
    ], eagerError: false); // Don't fail entire batch on single error
    
    final narrative = results[0] as StoryModel?;
    final imageBase64List = results[1] as List<String?>?;
    
    Logger.success('Parallel narrative and image generation completed');
    
    // Validate narrative
    if (narrative == null) {
      Logger.warning('Narrative generation failed, using fallback');
      return FallbackStoryRepository.createFallbackStory(preferences);
    }
    
    // ============================================
    // PHASE 2B: SEQUENTIAL AUDIO GENERATION (~5-10s)
    // ============================================
    Logger.info('Phase 2B: Generating audio narration from narrative text...');
    
    final storyWithAudio = await _genaiService.generateAudioForStory(
      narrative,
      narrative.id,
    );
    
    if (storyWithAudio == null) {
      Logger.warning('Audio generation failed, continuing without audio');
      // Use narrative without audio
    } else {
      narrative = storyWithAudio;
      Logger.success('Audio generation completed');
    }
    
    // ============================================
    // PHASE 3: UPLOAD IMAGES TO STORAGE (Parallel)
    // ============================================
    List<String?> imageUrls = [];
    
    if (imageBase64List != null && imageBase64List.isNotEmpty) {
      Logger.info('Uploading ${imageBase64List.length} images to storage...');
      
      final uploadFutures = <Future<String?>>[];
      for (int i = 0; i < imageBase64List.length; i++) {
        if (imageBase64List[i] != null) {
          uploadFutures.add(
            _storageService.uploadImage(
              childId: preferences.id!,
              storyId: narrative.id,
              pageNumber: i + 1,
              base64ImageData: imageBase64List[i]!,
            ),
          );
        } else {
          uploadFutures.add(Future.value(null));
        }
      }
      
      imageUrls = await Future.wait(uploadFutures);
      Logger.success('Image upload complete: ${imageUrls.where((url) => url != null).length}/${imageUrls.length} successful');
    } else {
      Logger.warning('No images to upload (generation may have failed)');
      imageUrls = List.filled(narrative.pages.length, null);
    }
    
    // ============================================
    // PHASE 4: ASSEMBLY & MAPPING (~2s)
    // ============================================(
    Logger.info('Phase 3: Assembling final story...');
    
    // Map images to pages BY INDEX (critical for correctness)
    for (int i = 0; i < narrative.pages.length; i++) {
      // Validate page order
      assert(
        narrative.pages[i].pageNumber == i + 1,
        'Page order mismatch at index $i: expected ${i + 1}, got ${narrative.pages[i].pageNumber}',
      );
      
      // Assign image URL (may be null if generation failed)
      narrative.pages[i] = StoryPage(
        pageNumber: narrative.pages[i].pageNumber,
        text: narrative.pages[i].text,
        imageUrl: i < imageUrls.length ? imageUrls[i] : null,
        audioUrl: narrative.pages[i].audioUrl,
        createdAt: narrative.pages[i].createdAt,
      );
      
      Logger.info(
        'Mapped: Page ${narrative.pages[i].pageNumber} ← imageUrls[$i] ${imageUrls[i] != null ? "✓" : "✗"}',
      );
    }
    
    // Audio already added to pages in Phase 2B (via generateAudioForStory())
    // Each page has its own audioUrl from TTS narration
    
    // Store outline in story metadata
    final finalStory = StoryModel(
      id: narrative.id,
      title: narrative.title,
      description: narrative.description,
      pages: narrative.pages,
      sessionType: narrative.sessionType,
      metadata: {
        ...?narrative.metadata,
        'outline': outline.toMap(), // Store for future reference
        'generation_method': 'outline_first_parallel',
        'character_count': outline.characters.length,
      },
      outline: outline, // Store outline object
      ready: true,
      priority: narrative.priority,
      createdAt: narrative.createdAt,
      generatedAt: DateTime.now(),
    );
    
    Logger.success('Story generated successfully: ${finalStory.title} (${finalStory.pageCount} pages)');
    return finalStory;
    
  } catch (e) {
    Logger.error('Failed to generate new story: $e');
    return null;
  }
}
```

**Key Changes**:
1. Three distinct phases with logging
2. Parallel execution of narrative + images + audio
3. Graceful degradation on image/audio failures
4. Explicit index-based page-image mapping with validation
5. Outline stored in both metadata and as object field

---

## Phase 5: Update ViewModel Layer (1 file)

### 5.1 Modify `lib/view_models/storybook_view_model.dart`

#### 5.1.1 Update Progress Messages for Sequential Flow

**Previous messages** (parallel execution):
- Phase 1: "Creating story structure..."
- Phase 2: "Generating content (narrative, images, audio)..."
- Phase 3: "Finalizing your story..."

**New messages** (sequential execution):
- Phase 1: "Creating story structure..."
- Phase 2: "Generating story and images..."
- Phase 2B: "Narrating your story with audio..."
- Phase 3: "Uploading content to storage..."
- Phase 4: "Finalizing your story..."

#### 5.1.2 Add Progress State

**Add Field**:
```dart
String? _progressMessage;
String? get progressMessage => _progressMessage;
```

**Add Setter**:
```dart
void _setProgressMessage(String? message) {
  _progressMessage = message;
  notifyListeners();
}
```

---

#### 5.1.2 Update `generateNewStory()` Method

**Modify to Track Progress**:

```dart
Future<void> generateNewStory(
  String parentUid,
  String childId,
  GamePreferences preferences, {
  String? contextTag,
}) async {
  _setLoading(true);
  _clearError();
  _startTime = DateTime.now().millisecondsSinceEpoch;

  try {
    // PHASE 1: Outline
    _setProgressMessage("Creating story structure...");
    Logger.info('Phase 1: Generating outline...');
    
    // Small delay to allow UI to update
    await Future.delayed(const Duration(milliseconds: 100));
    
    // PHASE 2: Narrative + Images (parallel)
    _setProgressMessage("Generating story and images...");
    Logger.info('Phase 2: Starting narrative and image generation...');
    
    // PHASE 2B: Audio (sequential)
    // Message will be updated in repository logger
    
    var story = await _repository.generateNewStory(
      preferences,
      contextTag: contextTag,
    );

    if (story == null) {
      Logger.warning('Story generation failed, using fallback');
      _setProgressMessage("Loading backup story...");
      story = FallbackStoryRepository.createFallbackStory(preferences);
    } else {
      // PHASE 3: Caching
      _setProgressMessage("Finalizing your story...");
      Logger.info('Phase 3: Caching story...');
      await _repository.cacheStory(parentUid, childId, story);
      Logger.info('Story generated and cached: ${story.title}');
    }

    _currentStory = story;
    _currentPageIndex = 0;
    _setProgressMessage(null); // Clear progress message
    
  } catch (e) {
    Logger.error('Exception while generating story: $e');
    _setProgressMessage("Using emergency backup story...");
    
    // Use emergency fallback
    _currentStory = FallbackStoryRepository.createEmergencyStory(preferences);
    _currentPageIndex = 0;
    _setProgressMessage(null);
  } finally {
    _setLoading(false);
  }
}
```

**Progress Messages**:
- Phase 1: "Creating story structure..."
- Phase 2: "Generating content (narrative, images, audio)..."
- Phase 3: "Finalizing your story..."
- Fallback: "Loading backup story..." or "Using emergency backup story..."

---

## Phase 6: Update UI Layer (1 file)

### 6.1 Modify `lib/screens/storybook_screen.dart`

#### 6.1.1 Update Loading Widget

**Find the Loading State Widget and Update**:

```dart
// In the build() method, modify the loading state
if (viewModel.isLoading) {
  return Scaffold(
    backgroundColor: Colors.deepPurple.shade50,
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 24),
          
          // NEW: Show progress message
          if (viewModel.progressMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                viewModel.progressMessage!,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                  color: Colors.deepPurple,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          
          // Optional: Show phase indicator
          if (viewModel.progressMessage != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _getPhaseIndicator(viewModel.progressMessage!),
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.deepPurple.shade300,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

// Add helper method for phase indicator
String _getPhaseIndicator(String message) {
  if (message.contains('structure')) return '● ○ ○ Phase 1 of 3';
  if (message.contains('content')) return '○ ● ○ Phase 2 of 3';
  if (message.contains('Finalizing')) return '○ ○ ● Phase 3 of 3';
  return '';
}
```

**Purpose**: Give user clear feedback on generation progress

---

## Phase 7: Configuration Setup (1 file)

### 7.1 Update `lib/main.dart`

#### 7.1.1 Add Environment Variables

**At top of file**:
```dart
const String mainApiKey = String.fromEnvironment(
  'GEMINI_API_KEY',
  defaultValue: '',
);

const String imageApiKey1 = String.fromEnvironment(
  'IMAGEN_API_KEY_1',
  defaultValue: '',
);

const String imageApiKey2 = String.fromEnvironment(
  'IMAGEN_API_KEY_2',
  defaultValue: '',
);
```

---

#### 7.1.2 Update GenerativeAIService Provider

**Find the Provider setup and modify**:

```dart
Provider<GenerativeAIService>(
  create: (_) {
    final apiKey = mainApiKey.isEmpty 
        ? 'YOUR_DEV_KEY_HERE' // Fallback for development
        : mainApiKey;
    
    final imageKeys = <String>[];
    
    // Add image keys if provided
    if (imageApiKey1.isNotEmpty) imageKeys.add(imageApiKey1);
    if (imageApiKey2.isNotEmpty) imageKeys.add(imageApiKey2);
    
    // If no image keys provided, will fall back to main key
    return GenerativeAIService(
      apiKey: apiKey,
      imageApiKeys: imageKeys.isEmpty ? null : imageKeys,
    );
  },
),
```

---

#### 7.1.3 Document Required Environment Variables

**Add comment in main.dart**:
```dart
/// Required environment variables:
/// - GEMINI_API_KEY: Main API key for text and audio generation
/// - IMAGEN_API_KEY_1: First image generation API key (optional, uses main key if not provided)
/// - IMAGEN_API_KEY_2: Second image generation API key (optional, uses main key if not provided)
///
/// To run with environment variables:
/// flutter run --dart-define=GEMINI_API_KEY=your_key \
///              --dart-define=IMAGEN_API_KEY_1=your_img_key1 \
///              --dart-define=IMAGEN_API_KEY_2=your_img_key2
```

---

## Phase 8: Update Fallback Repository (1 file)

### 8.1 Modify `lib/repositories/fallback_story_repository.dart`

**No major changes needed**, but ensure compatibility:

**Verify `createFallbackStory()` includes**:
```dart
return StoryModel(
  // ... existing fields ...
  outline: null, // Fallback stories don't have outlines
  // ... rest of fields ...
);
```

**Verify `createEmergencyStory()` includes**:
```dart
return StoryModel(
  // ... existing fields ...
  outline: null, // Emergency stories don't have outlines
  // ... rest of fields ...
);
```

**Purpose**: Ensure backward compatibility with stories that don't have outlines

---

## Phase 9: Testing Strategy

### 9.1 Unit Tests (Create `test/models/` files)

#### Test: `character_description_test.dart`
```dart
test('toPromptText() formats correctly', () {
  final char = CharacterDescription(
    name: 'Ali',
    appearance: 'young boy with brown skin',
    personality: 'curious',
    role: 'protagonist',
    visualReference: 'friendly style',
  );
  
  expect(char.toPromptText(), contains('Ali'));
  expect(char.toPromptText(), contains('brown skin'));
});

test('serialization round-trip', () {
  final char = CharacterDescription(...);
  final map = char.toMap();
  final deserialized = CharacterDescription.fromMap(map);
  expect(deserialized.name, char.name);
});
```

#### Test: `story_outline_test.dart`
```dart
test('toSummaryText() concatenates page summaries', () {
  final outline = StoryOutline(...);
  final summary = outline.toSummaryText();
  expect(summary, contains('Page 1:'));
  expect(summary, contains('Page 2:'));
});
```

---

### 9.2 Integration Tests

#### Test: Full Story Generation Flow with Sequential Audio
```dart
test('generates story with outline, parallel narrative+images, sequential audio', () async {
  final preferences = GamePreferences(...);
  final story = await repository.generateNewStory(preferences);
  
  expect(story, isNotNull);
  expect(story!.outline, isNotNull);
  expect(story.outline!.characters, isNotEmpty);
  expect(story.pages.length, greaterThan(4));
  
  // Verify page-image mapping
  for (int i = 0; i < story.pages.length; i++) {
    expect(story.pages[i].pageNumber, i + 1);
  }
  
  // Verify each page has audio (from sequential generation)
  for (int i = 0; i < story.pages.length; i++) {
    expect(story.pages[i].audioUrl, isNotNull,
      reason: 'Page ${i+1} should have audio from narrative TTS');
  }
});
```

#### Test: Character Consistency
```dart
test('character descriptions appear in image prompts', () async {
  final outline = await geminiService.generateStoryOutline(preferences);
  final prompt = geminiService._buildConsistentImagePrompt(
    'test scene',
    outline,
    1,
  );
  
  // Verify all characters mentioned
  for (var char in outline.characters) {
    expect(prompt, contains(char.name));
    expect(prompt, contains(char.appearance));
  }
});
```

#### Test: Sequential Audio Generation
```dart
test('generates audio sequentially after narrative completes', () async {
  final preferences = GamePreferences(...);
  final story = await repository.generateNewStory(preferences);
  
  expect(story, isNotNull);
  
  // Each page should have audio based on its narrative text
  for (final page in story.pages) {
    if (page.audioUrl != null) {
      // Audio exists for this page
      expect(page.text, isNotEmpty,
        reason: 'Page with audio should have narrative text');
    }
  }
});
```

#### Test: Graceful Degradation
```dart
test('continues without audio when TTS generation fails', () async {
  // Mock TTS service to return nulls
  final story = await repository.generateNewStory(preferences);
  
  expect(story, isNotNull);
  expect(story!.pages, isNotEmpty);
  // Story exists even if audio fails
  // Images may also be null, but narrative text exists
});
```

---

### 9.3 Manual Testing Checklist

- [ ] **Generate story and verify timing** (~60-75s total)
  - Phase 1: ~10s (outline generation)
  - Phase 2: ~40s (parallel narrative + images)
  - Phase 2B: ~5-10s (sequential audio generation)
  - Phase 3: ~5s (image upload)
  - Phase 4: ~2-3s (assembly & mapping)

- [ ] **Check Firestore document structure**
  - `outline` field exists
  - `outline.characters` array populated
  - `metadata.generation_method` = "outline_first_parallel"

- [ ] **Verify character consistency** (visual inspection)
  - Look at all 8 images
  - Characters should look ~70-85% similar across pages
  - Same clothing colors, hair style, general appearance

- [ ] **Test with different preferences**
  - Different themes (animals, space, ocean)
  - Different languages (if multilingual)
  - Different difficulty levels

- [ ] **Verify audio uses full narrative text**
  - Audio should match the exact narrative text of each page
  - Each page has its own audio file with full page narration
  - Audio URLs should be populated in final story

- [ ] **Check logs for character propagation**
  - Search logs for character descriptions
  - Verify they appear in image generation logs
  - Check for consistency warnings/errors

- [ ] **Test error scenarios**
  - Disconnect network mid-generation
  - Invalid API keys
  - Verify fallback stories work

---

## Phase 10: Verification & Validation

### 10.1 Performance Checks

**Measure and Log**:
```dart
final startTime = DateTime.now();

// Phase 1
final outlineStart = DateTime.now();
final outline = await generateOutline();
final outlineTime = DateTime.now().difference(outlineStart);
Logger.info('Phase 1 took: ${outlineTime.inSeconds}s');

// Phase 2 (Parallel)
final parallelStart = DateTime.now();
await Future.wait([...]);
final parallelTime = DateTime.now().difference(parallelStart);
Logger.info('Phase 2 took: ${parallelTime.inSeconds}s');

// Phase 2B (Sequential Audio)
final audioStart = DateTime.now();
final storyWithAudio = await generateAudioForStory(...);
final audioTime = DateTime.now().difference(audioStart);
Logger.info('Phase 2B took: ${audioTime.inSeconds}s');

// Total
final totalTime = DateTime.now().difference(startTime);
Logger.success('Total generation time: ${totalTime.inSeconds}s');
```

**Expected Results**:
- Phase 1: 8-12s
- Phase 2: 35-45s
- Phase 2B: 5-10s
- Phase 3: 5s
- Phase 4: 2-3s
- Total: 60-75s

---

### 10.2 Data Integrity Checks

**Verify in Firestore Console**:
```javascript
// Check a generated story document
{
  "title": "...",
  "pages": [...],
  "outline": {
    "characters": [
      {
        "name": "Ali",
        "appearance": "...",
        "role": "protagonist"
      }
    ],
    "art_style_instruction": "...",
    "color_palette": "...",
    "visual_seed": 123456
  },
  "metadata": {
    "generation_method": "outline_first_parallel",
    "character_count": 2
  }
}
```

---

### 10.3 Logging Verification

**Search logs for expected patterns**:
```bash
grep "Phase 1: Creating story structure" logs.txt
grep "Outline created with" logs.txt
grep "Phase 2: Generating narrative and images" logs.txt
grep "Batch 1:" logs.txt
grep "Batch 2:" logs.txt
grep "Phase 2B: Generating audio narration" logs.txt
grep "Audio generated for page" logs.txt
grep "Mapped: Page" logs.txt
```

**Expected output**:
```
[INFO] Phase 1: Creating story structure...
[SUCCESS] Outline created with 3 characters
[INFO] Phase 2: Generating narrative and images in parallel...
[INFO] Batch 1: Starting 4 images...
[INFO] Batch 2: Starting 4 images...
[SUCCESS] Parallel narrative and image generation completed
[INFO] Phase 2B: Generating audio narration from narrative text...
[SUCCESS] Audio generated for page 1
[SUCCESS] Audio generated for page 2
...
[SUCCESS] Audio generation completed
[INFO] Uploading images to storage...
[INFO] Mapped: Page 1 ← imageUrls[0] ✓
[INFO] Mapped: Page 2 ← imageUrls[1] ✓
...
```

---

### 10.4 Backward Compatibility Check

**Test old stories still load**:
```dart
// Load a story created before this update (no outline field)
final oldStory = await repository.fetchStoryFromBuffer(parentUid, childId, oldSessionId);

expect(oldStory, isNotNull);
expect(oldStory!.outline, isNull); // Old stories don't have outlines
expect(oldStory.pages, isNotEmpty); // But they still work
```

---

## Implementation Order Summary

1. ✅ **Phase 1-2**: Create models (foundation)
2. ✅ **Phase 3**: Update GenerativeAIService (core logic)
3. ✅ **Phase 4**: Update repository (orchestration)
4. ✅ **Phase 5**: Update ViewModel (state management)
5. ✅ **Phase 6**: Update UI (user feedback)
6. ✅ **Phase 7**: Setup configuration (API keys)
7. ✅ **Phase 8**: Update fallback (compatibility)
8. ✅ **Phase 9**: Write tests (validation)
9. ✅ **Phase 10**: Verify performance (metrics)

---

## Final Checks Before Deployment

- [ ] All 3 API keys obtained and stored securely
- [ ] Environment variables documented
- [ ] All tests passing
- [ ] Performance metrics within expected ranges (50-65s)
- [ ] Manual testing completed on multiple story types
- [ ] Logs reviewed for errors or warnings
- [ ] Fallback stories still work
- [ ] Backward compatibility verified
- [ ] Character consistency verified visually
- [ ] Code reviewed for potential issues

---

## Expected Outcomes

**Performance**: 45-55% faster story generation (60-75s vs 120-180s)
- Parallel narrative+images reduces time vs sequential
- Sequential audio ensures quality narration matching story text

**Character Consistency**: 70-85% visual similarity across images

**Audio Quality**: Perfect narration match (100%) since TTS uses actual narrative text

**User Experience**: Clear progress indicators showing:
- Story structure creation
- Content generation (parallel narrative+images)
- Audio narration generation (sequential)
- Storage upload
- Final assembly

**Data Quality**: Rich story metadata with character templates and per-page audio

**Error Handling**: Graceful degradation when individual services fail

**Scalability**: Easy to add 3rd image key if needed

**Maintainability**: Clear separation of concerns with new models and sequential flow

---

## Notes & Considerations

- **Sequential Audio**: TTS is intentionally sequential AFTER narrative completes, not parallel. This ensures:
  - Audio narration matches actual story text (not outlines)
  - Better quality voice-over
  - Each page has its own narration

- **Visual Seed**: Not all Imagen versions support seed parameter. If unsupported, consistency relies on prompt text alone (~60-70% vs 70-85% with seed)

- **API Rate Limits**: 2 image keys distribute load. With <2 concurrent users, should never hit limits

- **Cost**: No increase (same number of API calls, just with different parallelization pattern)

- **Rollback Plan**: Set `imageApiKeys` to `null` to revert to single-key sequential generation

- **Future Enhancement**: Could add image-to-image generation for 90%+ character consistency (requires API support)

- **Audio Per Page**: Each page gets its own audio file, stored separately in Cloud Storage

---

**Implementation Status**: ⏳ Ready to implement

**Review Status**: ✅ Architecture approved

**Next Action**: Begin Phase 1 (Create new model files)
