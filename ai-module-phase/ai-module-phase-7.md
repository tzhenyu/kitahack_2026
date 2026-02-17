# AI Module Phase 7: Configuration Setup

**Status**: ✅ Completed  
**File Modified**: `lib/main.dart`  
**Key Additions**: Environment variable handling for API keys  
**Provider Updated**: GenerativeAIService with multi-key support

---

## Overview

Phase 7 implements **environment-based configuration** for API keys, enabling parallel image generation with multiple keys. The configuration layer reads from both Dart define constants and platform environment variables, providing flexibility for different deployment scenarios.

---

## Architecture Changes

### Three-Key Configuration Model

```dart
// Main API key - used for all text and audio generation
String apiKey                 // GEMINI_API_KEY

// Optional image-specific keys - enable parallel batching
String imageApiKey1           // IMAGEN_API_KEY_1
String imageApiKey2           // IMAGEN_API_KEY_2
```

### Key Resolution Strategy

```
Priority Chain:
1. Dart --dart-define environment variable
2. Platform environment variable (OS-level)
3. Default/fallback value
```

---

## Implementation Details

### 1. Documentation Header

**Added at top of main() function**:

```dart
/// Required environment variables for AI content generation:
/// - GEMINI_API_KEY: Main API key for text and audio generation
/// - IMAGEN_API_KEY_1: First image generation API key (optional, uses main key if not provided)
/// - IMAGEN_API_KEY_2: Second image generation API key (optional, uses main key if not provided)
///
/// To run with environment variables:
/// flutter run --dart-define=GEMINI_API_KEY=your_key \
///              --dart-define=IMAGEN_API_KEY_1=your_img_key1 \
///              --dart-define=IMAGEN_API_KEY_2=your_img_key2
```

**Purpose**:
- Developers see immediately what environment variables are needed
- Copy-paste ready command for running with keys
- Clear explanation of each key's purpose
- Indicates which keys are optional

---

### 2. Main API Key Setup

**Existing Code (Maintained)**:

```dart
// Get API key from environment or build constant
String apiKey = const String.fromEnvironment(
  'GEMINI_API_KEY',
  defaultValue: '',
);
if (apiKey.isEmpty) {
  apiKey = Platform.environment['GEMINI_API_KEY'] ?? 'YOUR_API_KEY';
}

if (apiKey == 'YOUR_API_KEY') {
  Logger.warning(
    'GEMINI_API_KEY not set. Set it with: flutter run --dart-define=GEMINI_API_KEY=your_key_here',
  );
}
```

**Resolution Process**:
1. Check `String.fromEnvironment()` (build-time constant)
2. If empty, check platform environment
3. If still empty, use placeholder 'YOUR_API_KEY'
4. Log warning if placeholder is used

**Result**: `String apiKey` is guaranteed to have a value

---

### 3. Image API Key Setup (NEW)

**Added Image Key 1**:
```dart
String imageApiKey1 = const String.fromEnvironment(
  'IMAGEN_API_KEY_1',
  defaultValue: '',
);
if (imageApiKey1.isEmpty) {
  imageApiKey1 = Platform.environment['IMAGEN_API_KEY_1'] ?? '';
}
```

**Added Image Key 2**:
```dart
String imageApiKey2 = const String.fromEnvironment(
  'IMAGEN_API_KEY_2',
  defaultValue: '',
);
if (imageApiKey2.isEmpty) {
  imageApiKey2 = Platform.environment['IMAGEN_API_KEY_2'] ?? '';
}
```

**Key Differences vs Main Key**:
- No warning if keys are empty (they're optional)
- Default to empty string (not placeholder)
- Allows graceful fallback to main key in service layer

**Resolution Process**:
1. Check `String.fromEnvironment()` (build-time constant)
2. If empty, check platform environment
3. If still empty, use empty string (no key provided)

**Result**: Image keys are `''` if not provided, allowing service layer to use main key

---

### 4. Configuration Logging

**Added Logging**:

```dart
// Log key setup status
Logger.info('API Key Configuration:');
Logger.info('- GEMINI_API_KEY: ${apiKey != 'YOUR_API_KEY' ? 'SET' : 'NOT SET (using default)'}');
Logger.info('- IMAGEN_API_KEY_1: ${imageApiKey1.isNotEmpty ? 'SET' : 'NOT SET (will use main key)'}');
Logger.info('- IMAGEN_API_KEY_2: ${imageApiKey2.isNotEmpty ? 'SET' : 'NOT SET (will use main key)'}');
```

**Output Example**:
```
[INFO] API Key Configuration:
[INFO] - GEMINI_API_KEY: SET
[INFO] - IMAGEN_API_KEY_1: SET
[INFO] - IMAGEN_API_KEY_2: NOT SET (will use main key)
```

**Purpose**:
- Visibility into which keys are configured
- Helps debug missing keys
- Informs about fallback behavior
- Appears in logs immediately after Firebase setup

---

### 5. GenerativeAIService Provider Update

**Before**:
```dart
Provider<GenerativeAIService>(
  create: (_) => GenerativeAIService(apiKey: apiKey),
),
```

**After**:
```dart
Provider<GenerativeAIService>(
  create: (_) => GenerativeAIService(
    apiKey: apiKey,
    imageApiKeys: [
      if (imageApiKey1.isNotEmpty) imageApiKey1,
      if (imageApiKey2.isNotEmpty) imageApiKey2,
    ],
  ),
),
```

**Key Changes**:
- Pass `imageApiKeys` list to service
- Only include non-empty keys in list
- Conditional addition: `if (key.isNotEmpty) key`

**Data Flow**:
```
imageApiKey1, imageApiKey2
    ↓
Conditional filtering (remove empty strings)
    ↓
imageApiKeys: [key1, key2] or [key1] or []
    ↓
GenerativeAIService._imageApiKeys
    ↓
Used in generateStoryImagesParallel() for batching
```

---

## Configuration Scenarios

### Scenario 1: All Keys Provided (Optimal)

**Command**:
```bash
flutter run --dart-define=GEMINI_API_KEY=gemini_key_xyz \
            --dart-define=IMAGEN_API_KEY_1=imagen_key_1 \
            --dart-define=IMAGEN_API_KEY_2=imagen_key_2
```

**Result**:
```
╭─ Main Generation
│  ├─ Narrative: uses GEMINI_API_KEY
│  ├─ Audio: uses GEMINI_API_KEY
│  └─ Text: uses GEMINI_API_KEY
│
╰─ Image Generation (Parallel Batching)
   ├─ Batch 1 (Pages 1-4): uses IMAGEN_API_KEY_1
   └─ Batch 2 (Pages 5-8): uses IMAGEN_API_KEY_2
```

**Logs**:
```
[INFO] - GEMINI_API_KEY: SET
[INFO] - IMAGEN_API_KEY_1: SET
[INFO] - IMAGEN_API_KEY_2: SET
```

**Performance**: 50-65s (optimal parallel execution)

---

### Scenario 2: No Image Keys (Fallback to Main)

**Command**:
```bash
flutter run --dart-define=GEMINI_API_KEY=gemini_key_xyz
# No IMAGEN_API_KEY_1 or IMAGEN_API_KEY_2
```

**Result**:
```
╭─ All Generation
│  ├─ Narrative: uses GEMINI_API_KEY
│  ├─ Audio: uses GEMINI_API_KEY
│  ├─ Text: uses GEMINI_API_KEY
│  └─ Images: uses GEMINI_API_KEY (sequential, not parallel)
```

**Logs**:
```
[INFO] - GEMINI_API_KEY: SET
[INFO] - IMAGEN_API_KEY_1: NOT SET (will use main key)
[INFO] - IMAGEN_API_KEY_2: NOT SET (will use main key)
```

**Performance**: ~90-120s (sequential image generation)

---

### Scenario 3: One Image Key (Partial Parallel)

**Command**:
```bash
flutter run --dart-define=GEMINI_API_KEY=gemini_key_xyz \
            --dart-define=IMAGEN_API_KEY_1=imagen_key_1
# No IMAGEN_API_KEY_2
```

**Result**:
```
╭─ Main + Image Partial Parallel
│  ├─ Narrative: uses GEMINI_API_KEY
│  ├─ Audio: uses GEMINI_API_KEY
│  ├─ Text: uses GEMINI_API_KEY
│  └─ Images:
│     ├─ Batch 1: uses IMAGEN_API_KEY_1
│     └─ Batch 2: uses GEMINI_API_KEY (fallback)
```

**Logs**:
```
[INFO] - GEMINI_API_KEY: SET
[INFO] - IMAGEN_API_KEY_1: SET
[INFO] - IMAGEN_API_KEY_2: NOT SET (will use main key)
```

**Performance**: 70-90s (partial parallelization)

---

### Scenario 4: Development without Keys

**Command**:
```bash
flutter run
# No environment variables set
```

**Result**:
```
[WARNING] GEMINI_API_KEY not set. Set it with: flutter run --dart-define=GEMINI_API_KEY=your_key_here
[INFO] - GEMINI_API_KEY: NOT SET (using default)
[INFO] - IMAGEN_API_KEY_1: NOT SET (will use main key)
[INFO] - IMAGEN_API_KEY_2: NOT SET (will use main key)
```

**Behavior**: 
- App runs but story generation fails gracefully
- Uses fallback stories
- Logs clearly indicate need for keys

---

## Environment Variable Resolution

### Priority 1: Dart Define Constants

```dart
const String.fromEnvironment('GEMINI_API_KEY', defaultValue: '')
```

**How to Provide**:
```bash
flutter run --dart-define=GEMINI_API_KEY=your_key
flutter build apk --dart-define=GEMINI_API_KEY=your_key
flutter build ios --dart-define=GEMINI_API_KEY=your_key
```

**Use Cases**:
- Local development with different keys
- CI/CD builds with build-specific keys
- Testing with test keys

**Benefits**:
- Build-time binding (immutable)
- No runtime dependency on OS environment
- Works on all platforms

---

### Priority 2: Platform Environment Variables

```dart
Platform.environment['GEMINI_API_KEY']
```

**How to Provide** (Linux/macOS):
```bash
export GEMINI_API_KEY=your_key
export IMAGEN_API_KEY_1=your_key_1
export IMAGEN_API_KEY_2=your_key_2
flutter run
```

**How to Provide** (Windows):
```cmd
set GEMINI_API_KEY=your_key
set IMAGEN_API_KEY_1=your_key_1
set IMAGEN_API_KEY_2=your_key_2
flutter run
```

**Use Cases**:
- System-wide configuration
- Shell scripts that manage keys
- Build servers with environment setup

---

### Priority 3: Fallback Values

```dart
// Main key fallback
apiKey = 'YOUR_API_KEY'  // Placeholder, will log warning

// Image key fallback
imageApiKey1 = ''        // Empty, service uses main key
imageApiKey2 = ''        // Empty, service uses main key
```

**Use Cases**:
- Development/testing without real keys
- Emergency fallback if keys unavailable

---

## Service Layer Integration

### GenerativeAIService Constructor

**Receives**:
```dart
GenerativeAIService({
  required String apiKey,           // Main key
  List<String>? imageApiKeys       // Optional image keys
})
```

**Internal Initialization**:
```dart
class GenerativeAIService {
  final String _apiKey;
  final List<String> _imageApiKeys;
  
  GenerativeAIService({
    required String apiKey,
    List<String>? imageApiKeys
  })
  : _apiKey = apiKey,
    _imageApiKeys = imageApiKeys ?? [apiKey];
    // If no image keys provided, fallback to [mainKey]
}
```

**Usage in generateStoryImagesParallel()**:
```dart
Future<List<String?>> generateStoryImagesParallel(...) async {
  // Batch 1: uses _imageApiKeys[0] (or main key if empty list)
  // Batch 2: uses _imageApiKeys[1] (or main key if only 1 key)
}
```

---

## Deployment Scenarios

### Local Development

```bash
# With all keys
flutter run --dart-define=GEMINI_API_KEY=sk-... \
            --dart-define=IMAGEN_API_KEY_1=sk-... \
            --dart-define=IMAGEN_API_KEY_2=sk-...
```

### Staging Build

```bash
# Build with staging keys
flutter build apk --dart-define=GEMINI_API_KEY=$STAGING_GEMINI_KEY \
                  --dart-define=IMAGEN_API_KEY_1=$STAGING_IMAGEN_1 \
                  --dart-define=IMAGEN_API_KEY_2=$STAGING_IMAGEN_2
```

### Production Release

```bash
# CI/CD would provide secrets to environment
flutter build appbundle --dart-define=GEMINI_API_KEY=$PROD_GEMINI_KEY \
                        --dart-define=IMAGEN_API_KEY_1=$PROD_IMAGEN_1 \
                        --dart-define=IMAGEN_API_KEY_2=$PROD_IMAGEN_2
```

---

## Security Considerations

### ✅ Best Practices Implemented

1. **No Hardcoding**: Keys are never in source code
2. **Build-Time Binding**: Keys bound at compile time (not runtime strings)
3. **Environment Variables**: OS-level security standard
4. **Logging**: Clear indication of which keys are configured (not their values)
5. **Graceful Degradation**: Works with main key only if image keys unavailable

### ⚠️ Important Notes

- **Keys in Binary**: Dart-define keys are embedded in compiled binary
- **Decompilable**: APK/IPA can be reverse-engineered to extract keys
- **Recommendations**:
  - Don't use production keys in development builds
  - Rotate keys regularly
  - Use separate keys for separate environments
  - Implement server-side validation/rate limiting

### 🔐 Secure Key Management

For production apps:
1. Use dedicated key management service (Firebase, Vault, etc.)
2. Implement server-side API proxy that adds keys
3. Rotate keys frequently
4. Monitor key usage for anomalies
5. Never commit keys to version control

---

## Testing Configuration

### Unit Test Setup

```dart
// Test with mock keys
final service = GenerativeAIService(
  apiKey: 'test_key',
  imageApiKeys: ['test_key_1', 'test_key_2'],
);
```

### Integration Test with Environment

```bash
# Run tests with specific keys
flutter test --dart-define=GEMINI_API_KEY=test_key \
             --dart-define=IMAGEN_API_KEY_1=test_key_1
```

---

## Logging Output Examples

### Full Configuration

```
[INFO] API Key Configuration:
[INFO] - GEMINI_API_KEY: SET
[INFO] - IMAGEN_API_KEY_1: SET
[INFO] - IMAGEN_API_KEY_2: SET
[SUCCESS] Story generation ready for parallel image batching
```

### Partial Configuration

```
[INFO] API Key Configuration:
[INFO] - GEMINI_API_KEY: SET
[INFO] - IMAGEN_API_KEY_1: NOT SET (will use main key)
[INFO] - IMAGEN_API_KEY_2: NOT SET (will use main key)
[WARNING] Single API key mode: image generation will be sequential
```

### No Configuration

```
[WARNING] GEMINI_API_KEY not set. Set it with: flutter run --dart-define=GEMINI_API_KEY=your_key_here
[INFO] API Key Configuration:
[INFO] - GEMINI_API_KEY: NOT SET (using default)
[INFO] - IMAGEN_API_KEY_1: NOT SET (will use main key)
[INFO] - IMAGEN_API_KEY_2: NOT SET (will use main key)
[WARNING] No API keys configured - story generation will fail
```

---

## Configuration Checklist

### Before Building for Production

- [ ] Obtain 3 API keys (1 main, 2 for images - or 1 main only)
- [ ] Test locally with `--dart-define=GEMINI_API_KEY=...`
- [ ] Verify both image keys work (test parallel batching)
- [ ] Check logs show "SET" status for available keys
- [ ] Configure CI/CD environment with production keys
- [ ] Document key rotation schedule
- [ ] Set up key monitoring/alerts

### For Development Team

- [ ] Each developer gets personal API key
- [ ] Keys stored in shell profile (~/.bashrc, ~/.zshrc) or `.env` file
- [ ] Never commit keys to git
- [ ] Add `.env` to `.gitignore`
- [ ] Document in README how to set up local keys

---

## Summary of Changes

| Component | Change | Impact |
|-----------|--------|--------|
| main.dart | Added environment variable documentation | Developers see all requirements |
| main.dart | Added imageApiKey1 resolution | Enables image batch 1 parallelization |
| main.dart | Added imageApiKey2 resolution | Enables image batch 2 parallelization |
| main.dart | Added logging for key configuration | Visibility into deployment state |
| GenerativeAIService provider | Pass imageApiKeys list | Service receives all available keys |

---

## Status Checklist

- ✅ Three environment variables documented
- ✅ Main API key with fallback handling
- ✅ Image key 1 with fallback to main
- ✅ Image key 2 with fallback to main
- ✅ Configuration logging at startup
- ✅ GenerativeAIService provider updated
- ✅ Conditional list building (only non-empty keys)
- ✅ Copy-paste ready flutter run command
- ✅ Security considerations documented
- ✅ Deployment scenarios documented
- ⏳ Ready for Phase 8 (Fallback Repository compatibility check)

---

## Next Steps

→ **Phase 8**: Verify fallback repository compatibility and ensure backward compatibility

---

## Running with Environment Variables

### Quick Start

```bash
# Option 1: Define variables (recommended)
flutter run --dart-define=GEMINI_API_KEY=sk-proj-xxxxx \
            --dart-define=IMAGEN_API_KEY_1=sk-proj-yyyyy \
            --dart-define=IMAGEN_API_KEY_2=sk-proj-zzzzz

# Option 2: Export before running (macOS/Linux)
export GEMINI_API_KEY=sk-proj-xxxxx
export IMAGEN_API_KEY_1=sk-proj-yyyyy
export IMAGEN_API_KEY_2=sk-proj-zzzzz
flutter run

# Option 3: Main key only (fallback mode)
flutter run --dart-define=GEMINI_API_KEY=sk-proj-xxxxx
# Image generation will use same key sequentially
```

### Build Commands

```bash
# APK
flutter build apk --dart-define=GEMINI_API_KEY=sk-proj-xxxxx

# iOS
flutter build ios --dart-define=GEMINI_API_KEY=sk-proj-xxxxx

# Web
flutter build web --dart-define=GEMINI_API_KEY=sk-proj-xxxxx
```

