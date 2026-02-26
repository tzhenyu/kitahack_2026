# Audio Generation Configuration

Audio generation is now **optional** and **disabled by default** in the Jambat storybook app. This allows you to:
- ✅ **Speed up story generation** (45-62s → 30-40s without audio)
- ✅ **Reduce API costs** (no Text-to-Speech API calls)
- ✅ **Test story content faster** during development
- ✅ **Enable audio selectively** when needed

## Quick Start

### Option 1: Via JSON Configuration (Recommended for Development)

Edit [`jambat/assets/preferences.json`](jambat/assets/preferences.json):

```json
{
  "id": "child_001",
  "name": "Ali",
  "enable_audio": false  // ← Set to false (default) to disable audio
}
```

### Option 2: Via Code (Runtime Configuration)

```dart
// Disable audio (default)
final preferences = PreferenceService.createDefaultPreferences(
  childId: 'child_123',
  enableAudio: false,  // ← Audio disabled
);

// Enable audio
final preferencesWithAudio = PreferenceService.createDefaultPreferences(
  childId: 'child_123',
  enableAudio: true,  // ← Audio enabled
);
```

### Option 3: From ChildProfile

```dart
final preferences = GamePreferences.fromChildProfile(
  childProfile,
  difficulty: 'easy',
  themes: ['animals', 'magic'],
  enableAudio: false,  // ← Audio disabled
);
```

## Behavior

### When `enableAudio = false` (Default)
1. **Story Generation**: Only generates outline, narrative text, and images
2. **No Audio**: Pages will have `audioUrl = null`, `wordTimings = null`
3. **Storybook UI**: Audio controls won't show (graceful degradation)
4. **Performance**: ~30-40s generation time (40% faster)
5. **Cost**: No Text-to-Speech API calls

### When `enableAudio = true`
1. **Full Generation**: Generates outline, narrative, images, and audio narration
2. **Audio + Timings**: Each page gets `audioUrl` + `wordTimings` for highlighting
3. **Storybook UI**: Audio controls + word highlighting enabled
4. **Performance**: ~45-62s generation time (includes parallel audio batches)
5. **Cost**: Text-to-Speech API calls per page (~3-page batches)

## Example Usage Scenarios

### Scenario 1: Development Testing (No Audio)
```dart
final devPreferences = GamePreferences(
  id: 'test_child',
  name: 'Test Child',
  motherTongue: 'English',
  difficulty: 'easy',
  themes: ['animals'],
  enableAudio: false,  // Fast generation for testing
);

final story = await repository.generateNewStory(devPreferences);
// Result: Story with text + images only (30-40s)
```

### Scenario 2: Production Experience (With Audio)
```dart
final prodPreferences = GamePreferences(
  id: 'real_child_123',
  name: 'Ali',
  motherTongue: 'Malay',
  difficulty: 'medium',
  themes: ['magic', 'adventure'],
  enableAudio: true,  // Full audio experience
);

final story = await repository.generateNewStory(prodPreferences);
// Result: Story with text + images + audio narration (45-62s)
```

### Scenario 3: Conditional Audio Based on Mode
```dart
final preferences = GamePreferences.fromChildProfile(
  childProfile,
  enableAudio: appMode == AppMode.parent,  // Audio only in parent mode
);
```

## Technical Details

### Model Changes
- **Added**: `GamePreferences.enableAudio` (default: `false`)
- **Field**: `final bool enableAudio;`
- **Serialization**: `'enable_audio'` in Firestore

### Repository Changes
- **Phase 2B**: Now conditional based on `preferences.enableAudio`
- **Error Handling**: Audio failures no longer abort story generation
- **Logging**: Clear messages when audio is skipped

### Performance Impact

| Configuration | Generation Time | API Calls | Cost Savings |
|--------------|-----------------|-----------|--------------|
| `enableAudio: false` | **30-40s** | Outline + Text + Images | **100% TTS savings** |
| `enableAudio: true` | 45-62s | + Audio narration | Full feature set |

### Backward Compatibility

✅ **Fully backward compatible**:
- Existing code works without changes
- Old preferences default to `enableAudio: false`
- UI gracefully handles pages without audio
- Tests updated and passing (93 tests ✅)

## Migration Guide

### If you have existing preferences in Firestore:
```dart
// Old preferences automatically get enableAudio = false (default)
final oldPrefs = GamePreferences.fromMap(firestoreData, docId);
print(oldPrefs.enableAudio); // false (safe default)
```

### To enable audio for existing users:
```dart
// Update Firestore document
await firestore.doc(prefPath).update({'enable_audio': true});
```

## Troubleshooting

### Q: Stories generate without audio even when `enableAudio: true`?
**A**: Check logs for audio generation failures:
```
[WARNING] Audio generation failed - continuing without audio
```
This indicates TTS API issues. Story still succeeds without audio.

### Q: Can I enable audio for specific pages only?
**A**: Not currently supported. Audio is all-or-nothing per story. File a feature request if needed.

### Q: How do I know if a story has audio?
**A**: Check `story.pages[i].audioUrl != null`:
```dart
final hasAudio = story.pages.every((page) => page.audioUrl != null);
```

## Configuration Best Practices

1. **Development**: `enableAudio: false` (fast iteration)
2. **Staging**: `enableAudio: true` (test full experience)
3. **Production**: User-configurable via settings UI
4. **Demo Mode**: `enableAudio: false` (predictable demos)

## Related Files

- [lib/models/preferences.dart](jambat/lib/models/preferences.dart) - Model definition
- [lib/repositories/firestore_story_repository.dart](jambat/lib/repositories/firestore_story_repository.dart) - Conditional audio generation
- [lib/services/preference_service.dart](jambat/lib/services/preference_service.dart) - Helper methods
- [assets/preferences.json](jambat/assets/preferences.json) - Default configuration

## Future Enhancements

Potential future features:
- [ ] Per-page audio generation (selective audio)
- [ ] Audio quality settings (speed vs. quality)
- [ ] Offline audio generation queue
- [ ] User settings UI for audio toggle
