# AI Module Phase 1: Create New Data Models

**Date**: February 14, 2026  
**Status**: ✅ COMPLETED  
**Branch**: `zy-story`

## Summary

Phase 1 of the outline-first parallel content generation implementation has been completed successfully. Three new Dart data model files were created to support character consistency and story structure management.

## Files Created

### 1. `lib/models/character_description.dart`

**Purpose**: Store character details for visual consistency across all images

**Key Fields**:
- `String name` - Character's name (e.g., "Ali", "Wise Owl")
- `String appearance` - Detailed physical description (skin tone, hair, clothing, distinguishing features)
- `String personality` - Character traits (e.g., "curious, brave, kind")
- `String role` - Story role ("protagonist", "mentor", "antagonist", "sidekick")
- `String visualReference` - Art style notes (e.g., "children's book style, friendly expression")

**Key Methods**:
- `String toPromptText()` - Returns formatted string for image prompts: `"{name}: {appearance}, {visualReference}"`
- `Map<String, dynamic> toMap()` - Firestore serialization with snake_case keys
- `factory CharacterDescription.fromMap(Map<String, dynamic> map)` - Firestore deserialization with defaults

**Implementation Notes**:
- All fields are final (immutable design)
- Comprehensive doc comments following Effective Dart recommendations
- Safe deserialization with null coalescing operators
- No external dependencies required

---

### 2. `lib/models/outline_page.dart`

**Purpose**: Store page-level structure before narrative expansion

**Key Fields**:
- `int pageNumber` - Page number (1-indexed)
- `String summary` - Brief plot summary for this page (15-30 words)
- `String imageDescription` - Scene description for image generation
- `String sceneContext` - Additional context (location, time of day, mood, atmosphere)

**Key Methods**:
- `Map<String, dynamic> toMap()` - Firestore serialization
- `factory OutlinePage.fromMap(Map<String, dynamic> map)` - Firestore deserialization with defaults

**Implementation Notes**:
- Lightweight model focused on outline structure
- Prepared for later expansion into full narrative text
- Supports both audio generation (via summary) and image generation (via imageDescription)
- Safe deserialization with null coalescing operators

---

### 3. `lib/models/story_outline.dart`

**Purpose**: Master template for entire story generation, ensures consistency

**Key Fields**:
- `String id` - Unique identifier
- `String title` - Story title
- `String description` - One-sentence story summary
- `List<OutlinePage> pages` - 5-8 page outlines
- `List<CharacterDescription> characters` - All characters with descriptions
- `String artStyleInstruction` - Art style for all images (e.g., "watercolor children's book")
- `String colorPalette` - Color scheme (e.g., "warm browns, sky blue, forest green")
- `int visualSeed` - Seed for deterministic image generation
- `DateTime createdAt` - Creation timestamp

**Key Methods**:
- `String toSummaryText()` - Returns concatenated page summaries for audio generation. Format: `"Page 1: {summary}. Page 2: {summary}. ..."`
- `Map<String, dynamic> toMap()` - Firestore serialization including nested objects
- `factory StoryOutline.fromMap(Map<String, dynamic> map, String id)` - Firestore deserialization with nested list handling

**Implementation Notes**:
- Coordinates character descriptions and visual instructions for all content
- Automatically sorts pages by pageNumber in `toSummaryText()`
- Handles nested serialization/deserialization of pages and characters
- Safe datetime parsing with fallback to current time
- No external dependencies required

---

## Architecture Benefits

✅ **Character Consistency**: All character descriptions centralized and propagated to image generation prompts

✅ **Visual Coherence**: Single art style instruction and color palette applied across all images in a story

✅ **Content Synchronization**: Outline structure coordinates between narrative, image, and audio generation

✅ **Scalability**: Easy to add new visual parameters (e.g., lighting, perspective, etc.)

✅ **Immutability**: All models use final fields and factory constructors, supporting Flutter best practices

✅ **Firestore Compatibility**: Full serialization/deserialization with snake_case field names and safe JSON mapping

---

## Code Quality

All files follow **Effective Dart** guidelines:
- ✓ Proper `///` documentation comments for all public members
- ✓ Clear parameter documentation in constructor doc comments
- ✓ `lowerCamelCase` for identifiers (following Dart conventions)
- ✓ Immutable-style design (final fields in constructors)
- ✓ Safe deserialization with null coalescing and type casting
- ✓ Comprehensive `toString()` overrides for debugging

**Verification**: All three files pass static analysis with zero errors/warnings

---

## Example Data Model

```dart
// Character example
CharacterDescription(
  name: "Ali",
  appearance: "7-year-old boy with brown skin, big brown eyes, short curly black hair, wearing red polo shirt and blue shorts with white sneakers",
  personality: "curious, brave, kind, loves asking questions",
  role: "protagonist",
  visualReference: "children's book illustration style, warm colors, friendly expression",
)

// Page example
OutlinePage(
  pageNumber: 1,
  summary: "Ali discovers a mysterious glowing door in the garden at sunset",
  imageDescription: "Young boy standing in front of ornate wooden door with golden glow, surrounded by flowers, warm sunset lighting",
  sceneContext: "Garden at Ali's home, early evening, sense of wonder and discovery",
)

// Story outline example
StoryOutline(
  id: "story_001",
  title: "Ali and the Magic Door",
  description: "A young boy discovers a mysterious glowing door that leads to an adventure.",
  pages: [/* 5-8 OutlinePage objects */],
  characters: [/* CharacterDescription objects */],
  artStyleInstruction: "Watercolor children's book illustration, bright colors, soft edges",
  colorPalette: "warm browns, sky blue, forest green, sunset orange",
  visualSeed: 123456,
  createdAt: DateTime.now(),
)
```

---

## Next Steps (Phase 2)

The following phase will update the existing `story_model.dart` to:
1. Add optional `StoryOutline? outline` field
2. Update constructor to accept outline parameter
3. Update `toMap()` to serialize the outline field
4. Update `fromMap()` to deserialize the outline with null-safety

This will link the outline template to the final story for character continuity and future regeneration capability.

---

## Testing Status

- ✅ Static analysis: No errors/warnings
- ⏳ Unit tests: Pending Phase 9
- ⏳ Integration tests: Pending Phase 9
- ⏳ Manual validation: Pending implementation completion

---

## Related Files

- **Prerequisite**: None (Phase 1 has no dependencies)
- **Blocks**: Phase 2 (story_model.dart update) requires these models
- **Blocks**: Phase 3+ (GenerativeAIService, Repository, ViewModel enhancements)

---

## Verification Checklist

- [x] All three files created in `/lib/models/`
- [x] Zero syntax errors
- [x] All required fields present
- [x] All required methods implemented
- [x] Proper documentation comments
- [x] Safe deserialization with null coalescing
- [x] Firestore serialization format verified
- [x] Immutable-style design (final fields)
- [x] toString() overrides for debugging
- [x] Follows Effective Dart guidelines

---

**Phase 1 Status**: ✅ COMPLETE AND VERIFIED
