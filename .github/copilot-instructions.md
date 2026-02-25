---
description: 'Instructions for writing Dart and Flutter code following the official recommendations.'
applyTo: '**/*.dart'  
---

# Dart and Flutter

Best practices recommended by the Dart and Flutter teams. These instructions were taken from [Effective Dart](https://dart.dev/effective-dart) and [Architecture Recommendations](https://docs.flutter.dev/app-architecture/recommendations).

## Effective Dart

Over the past several years, we've written a ton of Dart code and learned a lot about what works well and what doesn't. We're sharing this with you so you can write consistent, robust, fast code too. There are two overarching themes:

1.  **Be consistent.** When it comes to things like formatting, and casing, arguments about which is better are subjective and impossible to resolve. What we do know is that being *consistent* is objectively helpful.

    If two pieces of code look different it should be because they *are* different in some meaningful way. When a bit of code stands out and catches your eye, it should do so for a useful reason.

2.  **Be brief.** Dart was designed to be familiar, so it inherits many of the same statements and expressions as C, Java, JavaScript and other languages. But we created Dart because there is a lot of room to improve on what those languages offer. We added a bunch of features, from string interpolation to initializing formals, to help you express your intent more simply and easily.

    If there are multiple ways to say something, you should generally pick the most concise one. This is not to say you should `code golf` yourself into cramming a whole program into a single line. The goal is code that is *economical*, not *dense*.

### The topics

We split the guidelines into a few separate topics for easy digestion:

*   **Style** – This defines the rules for laying out and organizing code, or at least the parts that `dart format` doesn't handle for you. The style topic also specifies how identifiers are formatted: `camelCase`, `using_underscores`, etc.

*   **Documentation** – This tells you everything you need to know about what goes inside comments. Both doc comments and regular, run-of-the-mill code comments.

*   **Usage** – This teaches you how to make the best use of language features to implement behavior. If it's in a statement or expression, it's covered here.

*   **Design** – This is the softest topic, but the one with the widest scope. It covers what we've learned about designing consistent, usable APIs for libraries. If it's in a type signature or declaration, this goes over it.

### How to read the topics

Each topic is broken into a few sections. Sections contain a list of guidelines. Each guideline starts with one of these words:

*   **DO** guidelines describe practices that should always be followed. There will almost never be a valid reason to stray from them.

*   **DON'T** guidelines are the converse: things that are almost never a good idea. Hopefully, we don't have as many of these as other languages do because we have less historical baggage.

*   **PREFER** guidelines are practices that you *should* follow. However, there may be circumstances where it makes sense to do otherwise. Just make sure you understand the full implications of ignoring the guideline when you do.

*   **AVOID** guidelines are the dual to "prefer": stuff you shouldn't do but where there may be good reasons to on rare occasions.

*   **CONSIDER** guidelines are practices that you might or might not want to follow, depending on circumstances, precedents, and your own preference.

Some guidelines describe an **exception** where the rule does *not* apply. When listed, the exceptions may not be exhaustive—you might still need to use your judgement on other cases.

This sounds like the police are going to beat down your door if you don't have your laces tied correctly. Things aren't that bad. Most of the guidelines here are common sense and we're all reasonable people. The goal, as always, is nice, readable and maintainable code.

### Rules

#### Style

##### Identifiers

*   DO name types using `UpperCamelCase`.
*   DO name extensions using `UpperCamelCase`.
*   DO name packages, directories, and source files using `lowercase_with_underscores`.
*   DO name import prefixes using `lowercase_with_underscores`.
*   DO name other identifiers using `lowerCamelCase`.
*   PREFER using `lowerCamelCase` for constant names.
*   DO capitalize acronyms and abbreviations longer than two letters like words.
*   PREFER using wildcards for unused callback parameters.
*   DON'T use a leading underscore for identifiers that aren't private.
*   DON'T use prefix letters.
*   DON'T explicitly name libraries.

##### Ordering

*   DO place `dart:` imports before other imports.
*   DO place `package:` imports before relative imports.
*   DO specify exports in a separate section after all imports.
*   DO sort sections alphabetically.

##### Formatting

*   DO format your code using `dart format`.
*   CONSIDER changing your code to make it more formatter-friendly.
*   PREFER lines 80 characters or fewer.
*   DO use curly braces for all flow control statements.

#### Documentation

##### Comments

*   DO format comments like sentences.
*   DON'T use block comments for documentation.

##### Doc comments

*   DO use `///` doc comments to document members and types.
*   PREFER writing doc comments for public APIs.
*   CONSIDER writing a library-level doc comment.
*   CONSIDER writing doc comments for private APIs.
*   DO start doc comments with a single-sentence summary.
*   DO separate the first sentence of a doc comment into its own paragraph.
*   AVOID redundancy with the surrounding context.
*   PREFER starting comments of a function or method with third-person verbs if its main purpose is a side effect.
*   PREFER starting a non-boolean variable or property comment with a noun phrase.
*   PREFER starting a boolean variable or property comment with "Whether" followed by a noun or gerund phrase.
*   PREFER a noun phrase or non-imperative verb phrase for a function or method if returning a value is its primary purpose.
*   DON'T write documentation for both the getter and setter of a property.
*   PREFER starting library or type comments with noun phrases.
*   CONSIDER including code samples in doc comments.
*   DO use square brackets in doc comments to refer to in-scope identifiers.
*   DO use prose to explain parameters, return values, and exceptions.
*   DO put doc comments before metadata annotations.

##### Markdown

*   AVOID using markdown excessively.
*   AVOID using HTML for formatting.
*   PREFER backtick fences for code blocks.

##### Writing

*   PREFER brevity.
*   AVOID abbreviations and acronyms unless they are obvious.
*   PREFER using "this" instead of "the" to refer to a member's instance.

#### Usage

##### Libraries

*   DO use strings in `part of` directives.
*   DON'T import libraries that are inside the `src` directory of another package.
*   DON'T allow an import path to reach into or out of `lib`.
*   PREFER relative import paths.

##### Null

*   DON'T explicitly initialize variables to `null`.
*   DON'T use an explicit default value of `null`.
*   DON'T use `true` or `false` in equality operations.
*   AVOID `late` variables if you need to check whether they are initialized.
*   CONSIDER type promotion or null-check patterns for using nullable types.

##### Strings

*   DO use adjacent strings to concatenate string literals.
*   PREFER using interpolation to compose strings and values.
*   AVOID using curly braces in interpolation when not needed.

##### Collections

*   DO use collection literals when possible.
*   DON'T use `.length` to see if a collection is empty.
*   AVOID using `Iterable.forEach()` with a function literal.
*   DON'T use `List.from()` unless you intend to change the type of the result.
*   DO use `whereType()` to filter a collection by type.
*   DON'T use `cast()` when a nearby operation will do.
*   AVOID using `cast()`.

##### Functions

*   DO use a function declaration to bind a function to a name.
*   DON'T create a lambda when a tear-off will do.

##### Variables

*   DO follow a consistent rule for `var` and `final` on local variables.
*   AVOID storing what you can calculate.

##### Members

*   DON'T wrap a field in a getter and setter unnecessarily.
*   PREFER using a `final` field to make a read-only property.
*   CONSIDER using `=>` for simple members.
*   DON'T use `this.` except to redirect to a named constructor or to avoid shadowing.
*   DO initialize fields at their declaration when possible.

##### Constructors

*   DO use initializing formals when possible.
*   DON'T use `late` when a constructor initializer list will do.
*   DO use `;` instead of `{}` for empty constructor bodies.
*   DON'T use `new`.
*   DON'T use `const` redundantly.

##### Error handling

*   AVOID catches without `on` clauses.
*   DON'T discard errors from catches without `on` clauses.
*   DO throw objects that implement `Error` only for programmatic errors.
*   DON'T explicitly catch `Error` or types that implement it.
*   DO use `rethrow` to rethrow a caught exception.

##### Asynchrony

*   PREFER async/await over using raw futures.
*   DON'T use `async` when it has no useful effect.
*   CONSIDER using higher-order methods to transform a stream.
*   AVOID using Completer directly.
*   DO test for `Future<T>` when disambiguating a `FutureOr<T>` whose type argument could be `Object`.

#### Design

##### Names

*   DO use terms consistently.
*   AVOID abbreviations.
*   PREFER putting the most descriptive noun last.
*   CONSIDER making the code read like a sentence.
*   PREFER a noun phrase for a non-boolean property or variable.
*   PREFER a non-imperative verb phrase for a boolean property or variable.
*   CONSIDER omitting the verb for a named boolean parameter.
*   PREFER the "positive" name for a boolean property or variable.
*   PREFER an imperative verb phrase for a function or method whose main purpose is a side effect.
*   PREFER a noun phrase or non-imperative verb phrase for a function or method if returning a value is its primary purpose.
*   CONSIDER an imperative verb phrase for a function or method if you want to draw attention to the work it performs.
*   AVOID starting a method name with `get`.
*   PREFER naming a method `to...()` if it copies the object's state to a new object.
*   PREFER naming a method `as...()` if it returns a different representation backed by the original object.
*   AVOID describing the parameters in the function's or method's name.
*   DO follow existing mnemonic conventions when naming type parameters.

##### Libraries

*   PREFER making declarations private.
*   CONSIDER declaring multiple classes in the same library.

##### Classes and mixins

*   AVOID defining a one-member abstract class when a simple function will do.
*   AVOID defining a class that contains only static members.
*   AVOID extending a class that isn't intended to be subclassed.
*   DO use class modifiers to control if your class can be extended.
*   AVOID implementing a class that isn't intended to be an interface.
*   DO use class modifiers to control if your class can be an interface.
*   PREFER defining a pure `mixin` or pure `class` to a `mixin class`.

##### Constructors

*   CONSIDER making your constructor `const` if the class supports it.

##### Members

*   PREFER making fields and top-level variables `final`.
*   DO use getters for operations that conceptually access properties.
*   DO use setters for operations that conceptually change properties.
*   DON'T define a setter without a corresponding getter.
*   AVOID using runtime type tests to fake overloading.
*   AVOID public `late final` fields without initializers.
*   AVOID returning nullable `Future`, `Stream`, and collection types.
*   AVOID returning `this` from methods just to enable a fluent interface.

##### Types

*   DO type annotate variables without initializers.
*   DO type annotate fields and top-level variables if the type isn't obvious.
*   DON'T redundantly type annotate initialized local variables.
*   DO annotate return types on function declarations.
*   DO annotate parameter types on function declarations.
*   DON'T annotate inferred parameter types on function expressions.
*   DON'T type annotate initializing formals.
*   DO write type arguments on generic invocations that aren't inferred.
*   DON'T write type arguments on generic invocations that are inferred.
*   AVOID writing incomplete generic types.
*   DO annotate with `dynamic` instead of letting inference fail.
*   PREFER signatures in function type annotations.
*   DON'T specify a return type for a setter.
*   DON'T use the legacy typedef syntax.
*   PREFER inline function types over typedefs.
*   PREFER using function type syntax for parameters.
*   AVOID using `dynamic` unless you want to disable static checking.
*   DO use `Future<void>` as the return type of asynchronous members that do not produce values.
*   AVOID using `FutureOr<T>` as a return type.

##### Parameters

*   AVOID positional boolean parameters.
*   AVOID optional positional parameters if the user may want to omit earlier parameters.
*   AVOID mandatory parameters that accept a special "no argument" value.
*   DO use inclusive start and exclusive end parameters to accept a range.

##### Equality

*   DO override `hashCode` if you override `==`.
*   DO make your `==` operator obey the mathematical rules of equality.
*   AVOID defining custom equality for mutable classes.
*   DON'T make the parameter to `==` nullable.

---

## Flutter Architecture Recommendations

This page presents architecture best practices, why they matter, and
whether we recommend them for your Flutter application.
You should treat these recommendations as recommendations,
and not steadfast rules, and you should
adapt them to your app's unique requirements.

The best practices on this page have a priority,
which reflects how strongly the Flutter team recommends it.

* **Strongly recommend:** You should always implement this recommendation if
  you're starting to build a new application. You should strongly consider
  refactoring an existing app to implement this practice unless doing so would
  fundamentally clash with your current approach.
* **Recommend**: This practice will likely improve your app.
* **Conditional**: This practice can improve your app in certain circumstances.

### Separation of concerns

You should separate your app into a UI layer and a data layer. Within those layers, you should further separate logic into classes by responsibility.

#### Use clearly defined data and UI layers.
**Strongly recommend**

Separation of concerns is the most important architectural principle.
The data layer exposes application data to the rest of the app, and contains most of the business logic in your application.
The UI layer displays application data and listens for user events from users. The UI layer contains separate classes for UI logic and widgets.

#### Use the repository pattern in the data layer.
**Strongly recommend**

The repository pattern is a software design pattern that isolates the data access logic from the rest of the application.
It creates an abstraction layer between the application's business logic and the underlying data storage mechanisms (databases, APIs, file systems, etc.).
In practice, this means creating Repository classes and Service classes.

#### Use ViewModels and Views in the UI layer. (MVVM)
**Strongly recommend**

Separation of concerns is the most important architectural principle.
This particular separation makes your code much less error prone because your widgets remain "dumb".

#### Use `ChangeNotifiers` and `Listenables` to handle widget updates.
**Conditional**

> There are many options to handle state-management, and ultimately the decision comes down to personal preference.

The `ChangeNotifier` API is part of the Flutter SDK, and is a convenient way to have your widgets observe changes in your ViewModels.

#### Do not put logic in widgets.
**Strongly recommend**

Logic should be encapsulated in methods on the ViewModel. The only logic a view should contain is:
* Simple if-statements to show and hide widgets based on a flag or nullable field in the ViewModel
* Animation logic that relies on the widget to calculate
* Layout logic based on device information, like screen size or orientation.
* Simple routing logic

#### Use a domain layer.
**Conditional**

> Use in apps with complex logic requirements.

A domain layer is only needed if your application has exceeding complex logic that crowds your ViewModels,
or if you find yourself repeating logic in ViewModels.
In very large apps, use-cases are useful, but in most apps they add unnecessary overhead.

### Handling data

Handling data with care makes your code easier to understand, less error prone, and
prevents malformed or unexpected data from being created.

#### Use unidirectional data flow.
**Strongly recommend**

Data updates should only flow from the data layer to the UI layer.
Interactions in the UI layer are sent to the data layer where they're processed.

#### Use `Commands` to handle events from user interaction.
**Recommend**

Commands prevent rendering errors in your app, and standardize how the UI layer sends events to the data layer.

#### Use immutable data models.
**Strongly recommend**

Immutable data is crucial in ensuring that any necessary changes occur only in the proper place, usually the data or domain layer.
Because immutable objects can't be modified after creation, you must create a new instance to reflect changes.
This process prevents accidental updates in the UI layer and supports a clear, unidirectional data flow.

#### Use freezed or built_value to generate immutable data models.
**Recommend**

You can use packages to help generate useful functionality in your data models, `freezed` or `built_value`.
These can generate common model methods like JSON ser/des, deep equality checking and copy methods.
These code generation packages can add significant build time to your applications if you have a lot of models.

#### Create separate API models and domain models.
**Conditional**

> Use in large apps.

Using separate models adds verbosity, but prevents complexity in ViewModels and use-cases.

### App structure

Well organized code benefits both the health of the app itself, and the team working on the code.

#### Use dependency injection.
**Strongly recommend**

Dependency injection prevents your app from having globally accessible objects, which makes your code less error prone.
We recommend you use the `provider` package to handle dependency injection.

#### Use `go_router` for navigation.
**Recommend**

Go_router is the preferred way to write 90% of Flutter applications.
There are some specific use-cases that go_router doesn't solve,
in which case you can use the `Flutter Navigator API` directly or try other packages found on `pub.dev`.

#### Use standardized naming conventions for classes, files and directories.
**Recommend**

We recommend naming classes for the architectural component they represent.
For example, you may have the following classes:

* HomeViewModel
* HomeScreen
* UserRepository
* ClientApiService

For clarity, we do not recommend using names that can be confused with objects from the Flutter SDK.
For example, you should put your shared widgets in a directory called `ui/core/`,
rather than a directory called `/widgets`.

#### Use abstract repository classes
**Strongly recommend**

Repository classes are the sources of truth for all data in your app,
and facilitate communication with external APIs.
Creating abstract repository classes allows you to create different implementations,
which can be used for different app environments, such as "development" and "staging".

### Testing

Good testing practices makes your app flexible.
It also makes it straightforward and low risk to add new logic and new UI.

#### Test architectural components separately, and together.
**Strongly recommend**

* Write unit tests for every service, repository and ViewModel class. These tests should test the logic of every method individually.
* Write widget tests for views. Testing routing and dependency injection are particularly important.

#### Make fakes for testing (and write code that takes advantage of fakes.)
**Strongly recommend**

Fakes aren't concerned with the inner workings of any given method as much
as they're concerned with inputs and outputs. If you have this in mind while writing application code,
you're forced to write modular, lightweight functions and classes with well defined inputs and outputs.

---

## Jambat Project Guidelines

This section contains project-specific conventions for the **Jambat EduTech app** - an AI-powered interactive storybook platform for parent-child interaction.

### Project Purpose

**Jambat** addresses the "iPad kid" problem by providing:
- **Engineered non-overstimulating content** (controlled colors, sounds, pacing)
- **Interactive learning** (active vs. passive engagement)
- **Localized, personalized content** based on parent preferences and location
- **Parent-child interaction tools** with soft-lock features and conversation prompts

### Architecture Overview

Jambat uses **MVVM + Repository Pattern** with strict layer separation following Flutter best practices:

```
lib/
├── models/          # Immutable data classes with fromMap/toMap
├── repositories/    # Abstract interfaces + Firestore implementations  
├── services/        # External API wrappers (Firebase, Gemini AI)
├── view_models/     # ChangeNotifier state management
├── screens/         # StatelessWidget pages using Consumer<T>
└── widgets/         # Reusable UI components
```

### Core Innovation: AI Content Pipeline

The app's **primary value** is **outline-first parallel story generation**:

```
INPUT: Child preferences + optional context (location, time, etc.)
    ↓
PHASE 1: Generate Story Outline (8-12s)
    - Character consistency framework via CharacterDescription
    - 5-8 page structure with StoryOutline
    ↓
PHASE 2: Parallel Generation (35-45s)
    ├─ Narrative text generation (8-12s)
    ├─ Image Batch 1 w/ API key 1 (20-30s, concurrent)
    ├─ Image Batch 2 w/ API key 2 (20-30s, concurrent)  
    └─ Audio narration (3-page batches, max 3 concurrent, 5-8s per batch)
    ↓
PHASE 3: Finalize & Store in Firestore (2-5s)
    ↓  
OUTPUT: Complete interactive story (45-62s total)
```

**Performance Achievement**: **2.7x-3.0x speedup** over sequential generation (from ~130s to 45-62s). Audio parallelization reduced PHASE 2 from 38-52s to 35-45s.

### Layer Conventions & Recent Implementations

#### Models (`lib/models/`)
- File: `snake_case.dart` → Class: `UpperCamelCase`
- All fields `final` (immutable)
- Factory: `fromMap(Map<String, dynamic> map, String id)` for Firestore deserialization
- Method: `toMap()` for serialization
- **Recent Addition**: `WordTiming` model for synchronized audio highlighting

```dart
class ModelName {
  final String id;
  final String field;
  
  ModelName({required this.id, required this.field});
  
  factory ModelName.fromMap(Map<String, dynamic> map, String id) => ModelName(
    id: id,
    field: map['field'] as String? ?? '',
  );
  
  Map<String, dynamic> toMap() => {'field': field};
}
```

**Key Models**:
- `StoryModel`: Complete story with pages, outline, session metadata
- `StoryOutline`: AI generation template for character/style consistency  
- `WordTiming`: Audio synchronization for word-level highlighting
- `ChildProfile`: User preferences for content personalization
- `AppConfig`: User settings, mode switching, PIN authentication

#### Repositories (`lib/repositories/`)
- **Abstract interface**: `*_repository.dart` (e.g., `auth_repository.dart`)
- **Implementation**: `firestore_*_repository.dart` or `firebase_*_repository.dart`
- Dependencies injected via constructor
- Methods return `Future<T?>` for error handling
- **Critical**: Repository sanitization methods must preserve all model fields

```dart
// Abstract interface
abstract class ExampleRepository {
  Future<Model?> fetch(String id);
  Future<void> save(Model model);
}

// Implementation
class FirestoreExampleRepository implements ExampleRepository {
  final FirestoreService _firestoreService;
  FirestoreExampleRepository({required FirestoreService firestoreService})
      : _firestoreService = firestoreService;
  
  @override
  Future<Model?> fetch(String id) async { ... }
}
```

**Core Repository**: `FirestoreStoryRepository` (~650 lines) contains the **entire AI content pipeline**:
- 3-phase story generation with parallel processing
- Multi-API key optimization for image generation
- Firestore caching with proper serialization
- **Recent Fix**: Word timing preservation in sanitization methods

#### Services (`lib/services/`)
- Thin wrappers around external SDKs (Firebase Auth, Gemini, Storage)
- Private SDK instances: `final FirebaseAuth _auth = FirebaseAuth.instance;`
- Use `Logger.info()` / `Logger.error()` for debugging
- **Recent Addition**: `WordTimingService` for audio synchronization

**Key Services**:
- `GeminiService`: **AI orchestration** (~1543 lines) using Gemini 2.5 Flash Lite for text/audio + Imagen 4.0 for images
  - **Text & Narrative** (Gemini 2.5 Flash Lite): YAML-based generation with fallback patterns
    - Eliminates Unicode escaping issues with non-Latin scripts (Malay, Arabic, etc.)
    - Supports literal block scalars (`|`) for quote-safe narrative text
    - 3-phase multi-pattern YAML extraction with fallback strategies
  - **Image Generation** (Imagen 4.0 fast): Migrated Feb 2025 to reduce quota pressure
    - Endpoint: `imagen-4.0-fast-generate-001:predict` (was `gemini-2.5-flash:generateContent`)
    - **Parameters**: `aspectRatio: '1:1'`, `outputPixelRatio: '512x512'`, `sampleCount: 1`
    - **Response**: Extracts from `predictions[0].bytesBase64Encoded` (was `candidates[0].content.parts[].inline_data.data`)
    - **Prompts**: `_buildConsistentImagePrompt()` optimized for Imagen quality/style preferences
    - **Batch split**: Maintains 2-key round-robin (Batch 1→Key1, Batch 2→Key2)
  - **Audio Generation** (Gemini TTS): Parallel generation with max 3 concurrent batches
    - Exponential backoff retry logic (1s, 2s, 4s) for rate limit handling (~429 errors)
  - **Helper Methods**: `_extractYamlFromResponse()`, `_convertYamlToDart()`, `_parseYamlToMap()`
  - **Dependency**: `yaml: ^3.1.0` for pure Dart YAML parsing
- `AuthService`: Google OAuth + Firebase Auth integration
- `StorageService`: Firebase Storage for generated images and audio files
- `WordTimingService`: Calculate word timings and find highlighted words during audio playback

#### ViewModels (`lib/view_models/`)
- Extend `ChangeNotifier`
- Private state with public getters: `bool _isLoading; bool get isLoading => _isLoading;`
- Pattern: `_setLoading(bool)` + `notifyListeners()`
- Repositories injected via constructor
- Methods return `Future<bool>` for success/failure
- **Recent Enhancement**: Audio position tracking for word highlighting

```dart
class ExampleViewModel extends ChangeNotifier {
  final ExampleRepository _repository;
  bool _isLoading = false;
  bool get isLoading => _isLoading;
  String? _errorMessage;
  String? get errorMessage => _errorMessage;
  
  ExampleViewModel({required ExampleRepository repository}) : _repository = repository;
  
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
  
  Future<bool> doSomething() async {
    _setLoading(true);
    try {
      await _repository.fetch('id');
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      return false;
    } finally {
      _setLoading(false);
    }
  }
```
```

**Key ViewModels**:
- `StorybookViewModel`: **Gaming state** (~350 lines) with audio playback, word highlighting, page navigation
- `LoginViewModel`: Auth flow with mode detection (parent/child routes)
- `SettingsViewModel`: PIN management and mode switching

#### Screens (`lib/screens/`)
- File: `*_screen.dart`, Class: `*Screen`
- Use `Consumer<ViewModel>` for reactive UI updates
- Use `context.read<ViewModel>()` for one-off actions
- Minimal logic—delegate to ViewModel
- **Recent Enhancement**: Word highlighting UI in storybook

**Core Screens**:
- `StorybookScreen`: **Gaming Module UI** (~400 lines) with page-swipe reader, progress indicators, audio controls
- `LoginScreen`: Google Sign-In authentication
- `OnboardingScreen`: Child profile creation form (separate from chatbot)
- `ChatScreen`: **Preference-collection chatbot** — opened per-child from `ParentHome`, requires `parentUid` + `childId` params, calls `viewModel.initChat()` in `initState`
- `ParentHome`/`ChildHome`: Mode-specific dashboards

### Dependency Injection (`main.dart`)

Uses `provider` package with `MultiProvider` in **strict order**:

```dart
MultiProvider(
  providers: [
    // 1. Services (stateless)
    Provider<GenerativeAIService>(create: (_) => GenerativeAIService(apiKey: key)),
    Provider<AuthService>(create: (_) => AuthService()),
    Provider<StorageService>(create: (_) => StorageService()),
    Provider<WordTimingService>(create: (_) => WordTimingService()),
    Provider<ChatService>(create: (_) => ChatService(apiKey: key)), // Direct Gemini HTTP
    
    // 2. Repositories (register as abstract type)
    Provider<AuthRepository>(
      create: (ctx) => FirebaseAuthRepository(authService: ctx.read<AuthService>()),
    ),
    Provider<StoryRepository>(
      create: (ctx) => FirestoreStoryRepository(
        genaiService: ctx.read<GenerativeAIService>(),
        storageService: ctx.read<StorageService>(),
        wordTimingService: ctx.read<WordTimingService>(),
      ),
    ),
    Provider<ChatRepository>(
      create: (ctx) => GeminiChatRepository(
        chatService: ctx.read<ChatService>(),
        firestoreService: ctx.read<FirestoreService>(),
      ),
    ),
    
    // 3. ViewModels (ChangeNotifierProvider)
    ChangeNotifierProvider<LoginViewModel>(
      create: (ctx) => LoginViewModel(repository: ctx.read<AuthRepository>()),
    ),
    ChangeNotifierProvider<StorybookViewModel>(
      create: (ctx) => StorybookViewModel(
        repository: ctx.read<StoryRepository>(),
        wordTimingService: ctx.read<WordTimingService>(),
      ),
    ),
    ChangeNotifierProvider<ChatViewModel>(
      create: (ctx) => ChatViewModel(repository: ctx.read<ChatRepository>()),
    ),
  ],
)
```

### Audio Auto-Advance Implementation

**Purpose**: Automatically advance to the next page when current page's audio completes, creating seamless story experience without requiring manual pagination.

**Files Modified**:
- [lib/view_models/storybook_view_model.dart](lib/view_models/storybook_view_model.dart)
- [lib/screens/storybook_screen.dart](lib/screens/storybook_screen.dart)

**Key Features**:

#### 1. **Auto-Advance State Tracking** ([storybook_view_model.dart lines 24-26](lib/view_models/storybook_view_model.dart#L24-L26))

```dart
bool _autoAdvanceEnabled = true;        // Enabled by default, disabled on manual pause
bool _isAutoAdvancing = false;          // Guard against double-triggers
Function(int pageIndex)? _onPageChangeRequested; // Callback for PageView sync
```

#### 2. **Audio Completion Handler** ([storybook_view_model.dart lines 109-118](lib/view_models/storybook_view_model.dart#L109-L118))

When audio naturally completes (`ProcessingState.completed`):
- ✅ **If auto-advance enabled + has next page**: Trigger `_autoAdvanceToNextPage()`
- ❌ **Otherwise**: Call `pauseAudio()` (end of story or manual pause)

```dart
_audioPlayer.playerStateStream.listen((state) {
  if (state.processingState == ProcessingState.completed) {
    Logger.info('Audio playback completed');
    if (_autoAdvanceEnabled && !_isAutoAdvancing && hasNextPage) {
      _autoAdvanceToNextPage();
    } else {
      pauseAudio();
    }
  }
});
```

#### 3. **Manual Pause Disables Auto-Advance** ([storybook_view_model.dart lines 264-274](lib/view_models/storybook_view_model.dart#L264-L274))

```dart
Future<void> pauseAudio() async {
  _isPlaying = false;
  _autoAdvanceEnabled = false; // ← CRITICAL: Disable auto-advance
  _highlightedWordIndex = null;
  notifyListeners();
  await _audioPlayer.pause();
  Logger.info('Audio playback paused - auto-advance disabled');
}
```

#### 4. **Resume Re-Enables Auto-Advance** ([storybook_view_model.dart lines 244-257](lib/view_models/storybook_view_model.dart#L244-L257))

```dart
Future<void> playAudio() async {
  // ...
  _isPlaying = true;
  _autoAdvanceEnabled = true; // ← CRITICAL: Re-enable on resume
  _clearError();
  notifyListeners();
  // Load and play audio...
  Logger.info('Audio playback started - auto-advance enabled');
}
```

#### 5. **Auto-Advance Logic** ([storybook_view_model.dart lines 287-336](lib/view_models/storybook_view_model.dart#L287-L336))

```dart
Future<void> _autoAdvanceToNextPage() async {
  if (_isAutoAdvancing) return; // Guard against race conditions
  
  _isAutoAdvancing = true;
  try {
    int nextPageIndex = _currentPageIndex + 1;
    
    // Skip pages without audio URLs
    while (nextPageIndex < totalPages &&
        (_currentStory?.pages[nextPageIndex].audioUrl == null ||
            _currentStory!.pages[nextPageIndex].audioUrl!.isEmpty)) {
      Logger.info('Skipping page ${nextPageIndex + 1} (no audio)');
      nextPageIndex++;
    }
    
    // Advance to page with audio
    if (nextPageIndex < totalPages) {
      _currentPageIndex = nextPageIndex;
      _highlightedWordIndex = null;
      _onPageChangeRequested?.call(nextPageIndex); // ← PageView sync
      notifyListeners();
      await playAudio(); // Load audio on new page
    } else {
      // Last page reached, stop
      Logger.info('No more pages - stopping auto-advance');
      await pauseAudio();
    }
  } catch (e) {
    Logger.error('Auto-advance failed: $e');
    _setError('Failed to advance: $e');
  } finally {
    _isAutoAdvancing = false;
  }
}
```

#### 6. **PageView Synchronization** ([storybook_screen.dart lines 34-46](lib/screens/storybook_screen.dart#L34-L46))

Register callback in `_loadStory()` to sync PageView when ViewModel advances:

```dart
void _loadStory() {
  final viewModel = context.read<StoryViewModel>();
  
  // Register PageView sync callback
  viewModel.setPageChangeCallback((pageIndex) {
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        pageIndex,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    }
  });
  
  viewModel.loadStory(widget.parentUid, widget.childId, widget.sessionId);
}
```

**Behavior Matrix**:

| Event | Auto-Advance Enabled | Enabled After | Action |
|-------|---------------------|---|--------|
| Audio completes naturally | `true` | `true` | Advance to next page, play audio |
| Audio completes naturally | `false` | `false` | Pause (user manually paused earlier) |
| User taps Pause mid-playback | N/A | `false` | Set `_autoAdvanceEnabled = false`, pause audio |
| User taps Play after pause | N/A | `true` | Set `_autoAdvanceEnabled = true`, resume audio |
| Page has no audio | N/A | N/A | Skip page, find next page with audio |
| Last page audio completes | N/A | N/A | Pause (no next page to advance to) |
| Manual page nav (buttons/swiping) | N/A | N/A | Works independently, auto-advance logic unaffected |

**Error Handling**:
- ✅ Pages without audio don't crash—user must manually navigate those
- ✅ If `playAudio()` fails on next page, error logged, user can retry
- ✅ Guard flag `_isAutoAdvancing` prevents race conditions
- ✅ All failures caught, logged, UI given clear error message

**Logging** (for debugging):
```
[INFO] Audio playback completed
[INFO] Auto-advance status: enabled=true, inProgress=false, hasNext=true, currentPage=1, totalPages=8
[INFO] Starting auto-advance from page 1
[INFO] Auto-advancing to page 2 (audio available)
[INFO] Playing audio on new page 2
[INFO] Audio playback started - auto-advance enabled
```

### Module Status & Implementation

| Module | Status | Key Files | Notes |
|--------|--------|-----------|--------|
| **Login** | ✅ Complete | `screens/login_screen.dart`, `view_models/login_view_model.dart` | Google Auth + PIN mode switching |
| **Gaming (Storybook)** | ✅ Complete | `screens/storybook_screen.dart`, `widgets/story_page_widget.dart` | **68 passing tests**, word highlighting system, **audio auto-advance** |
| **Audio Auto-Advance** | ✅ Complete | `view_models/storybook_view_model.dart`, `screens/storybook_screen.dart` | Auto-advances to next page when audio completes. Skips pages without audio. User pause disables auto-advance; resume re-enables it. |
| **Vocabulary Game** | ✅ **Complete** | `screens/vocabulary_game_screen.dart`, `view_models/vocabulary_game_view_model.dart`, `widgets/drop_zone_widget.dart`, `repositories/vocabulary_repository.dart` | **Fully functional drag-and-drop word assembly game**. Launches after story completion. Features: difficulty progression (30s/20s/10s timers), retry system (15s), TTS pronunciation, horizontal scrolling drop zones, auto-advance with 2s achievement screen, double-pop navigation, Firestore metrics logging. **Critical patterns**: State reset on load (_isGameComplete flag), parentUid parameter fix, addPostFrameCallback loading pattern. |
| **Content Manager** | ✅ Complete | `repositories/firestore_story_repository.dart` | **Full AI pipeline**, buffer management, parallel processing |
| **Image Generation** | ✅ **Feb 2025** | `services/gemini_service.dart` (_generateSingleImage, _buildConsistentImagePrompt) | **Migrated from Gemini 2.5 Flash to Imagen 4.0 fast model**. Endpoint: `imagen-4.0-fast-generate-001:predict`. Parameters: 1:1 aspect ratio, 512x512 output, sampleCount=1. Response extracts `predictions[0].bytesBase64Encoded`. Batch split preserved (Key1→Batch1, Key2→Batch2). Reduces quota pressure while maintaining quality. |
| **Word Timing System** | ✅ **Recent** | `models/word_timing.dart`, `services/word_timing_service.dart` | **Audio synchronization** for text highlighting during playback |

| **Audio Parallelization** | ✅ **Recent** | `services/gemini_service.dart` (_generateAudioWithRetry) | **Max 3 concurrent audio batches**, exponential backoff retry (1s, 2s, 4s), **graceful partial failures** (some pages can skip audio) |
| **Optional Audio Generation** | ✅ **New** | `models/preferences.dart`, `repositories/firestore_story_repository.dart` | **Audio is now optional** via `GamePreferences.enableAudio` flag (default: `false`). Reduces generation time from 45-62s to 30-40s. See [AUDIO_CONFIGURATION.md](../AUDIO_CONFIGURATION.md) for details. |
| **YAML Content Generation** | ✅ **Phase 5** | `services/gemini_service.dart`, `test/yaml_parsing_test.dart` | **JSON→YAML switch**, literal block scalars, 4-pattern extraction, full Unicode support, **76+ tests passing** |
| **Error Handling** | ✅ **Recent** | `repositories/firestore_story_repository.dart`, `view_models/storybook_view_model.dart` | **Graceful degradation**: Audio failures don't abort story. Only complete generation failure (null narrative/images) aborts. |
| **AI Summary** | ✅ **COMPLETE** | `lib/repositories/firestore_game_summary_repository.dart`, `lib/models/{game_summary, metrics_snapshot, summary_content}.dart`, `lib/view_models/game_summary_view_model.dart`, `lib/screens/game_summary_screen.dart` | **On-demand AI analysis** of vocabulary metrics. 4-step pipeline: fetch→aggregate→AI generate→save. Parent insights in child's native language. 3-section response (narrative, stats, recommendations). **33/33 tests passing**. **All bugs fixed**: Firestore Timestamp conversion, parentUid parameter propagation, BuildContext safety patterns. |
| **Chatbot** | ✅ **COMPLETE** | `lib/screens/chat_screen.dart`, `lib/view_models/chat_view_model.dart`, `lib/repositories/chat_repository.dart`, `lib/services/chat_services.dart`, `lib/models/chat_message.dart` | **Gemini-direct multi-turn preference collection** (no Cloud Functions). Collects language, values, themes, difficulty via function calling. `save_child_preferences` Gemini function fires atomically when all 4 fields gathered → `FirestoreService.updateChildPreferences()`. Accessed per-child from `ParentHome` card. `ChatViewModel.initChat(parentUid, childId)` resets state between children. |
| **Location** | ❌ Future | Dependencies commented out | Needs `LocationService` + Google Places integration |
| **Interaction** | ❌ Future | TBD | Conversation prompts + DND timer |

### Data Flow & Architecture

```
Parent Preferences → Content Generation → Firestore Buffer
                                              ↓
Child Session ← Gaming Module ← Content Manager reads buffer
      ↓                              ↓
  Story Complete → Vocabulary Game → Vocab Session Logs
      ↓                 ↓                    ↓
  Game Logs → Summary Module  Word Highlighting (Audio Sync)
      ↓
Parent Dashboard
```

### Performance Benchmarks

- **Story Generation (with audio)**: 45-62 seconds ✅
- **Story Generation (without audio)**: 30-40 seconds ✅ **~40% faster**
- **Parallel Processing**: 2.7x-3.0x speedup over sequential (from ~130s to 45-62s)
- **Audio Phase**: Reduced from 15-25s (sequential) to 5-8s (3-way parallel batches)
- **Audio Configuration**: Controlled via `GamePreferences.enableAudio` (default: `false`)
- **Test Coverage**: 93+ tests passing, 88% coverage
- **Word Timing Accuracy**: Proportional distribution with millisecond precision
- **Vocabulary Game**: 3-5 words per session, difficulty auto-adjusts, metrics logged to Firestore

### Build & Development Commands

**Local Development Setup**:
```bash
cd jambat/

# Install dependencies
flutter pub get

# Start Firebase emulators (RECOMMENDED for development)
firebase emulators:start --import=emulator_data

# Run app with API keys
flutter run --dart-define=GEMINI_API_KEY=your_key \
           --dart-define=IMAGEN_API_KEY_1=your_img_key1 \
           --dart-define=IMAGEN_API_KEY_2=your_img_key2
```

**Testing & Quality**:
```bash
# Run all tests (68 tests)
flutter test

# Run specific test suites
flutter test test/models/word_timing_test.dart
flutter test test/performance/generation_benchmark_test.dart
flutter test test/integration/story_generation_test.dart

# Format code (ALWAYS before commits)
dart format lib/ test/

# Analyze code
flutter analyze

# Check test coverage
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

### Vocabulary Game Implementation

**Purpose**: Interactive drag-and-drop word assembly game using vocabulary words extracted from the story by Gemini AI.

**Key Files**:
- `lib/screens/vocabulary_game_screen.dart`: Main game UI with PageView for word progression
- `lib/view_models/vocabulary_game_view_model.dart`: Game state, timer, difficulty progression, metrics
- `lib/widgets/drop_zone_widget.dart`: Horizontal scrolling drop zones for letter placement
- `lib/widgets/letter_box_widget.dart`: Draggable letter tiles
- `lib/widgets/vocab_success_widget.dart`: Word definition overlay after correct answer
- `lib/widgets/vocab_failure_widget.dart`: Retry/skip overlay on timer expiration
- `lib/repositories/vocabulary_repository.dart`: Firestore metrics persistence

**Game Flow**:
1. **Launch from Story**: After finishing story, "Finish Story" button checks for vocabulary words
2. **Word Selection**: Randomly selects 3-5 words from 8-12 AI-generated vocabulary words
3. **Game Loop**: For each word:
   - Show definition hint and letter count
   - Start countdown timer (30s easy / 20s medium / 10s hard)
   - Player drags letters into drop zone slots
   - Submit answer when all slots filled
   - On success: Show definition for 3s, auto-advance to next word
   - On failure/timeout: Show retry option (15s) or skip
   - Track metrics: time taken, retry count, difficulty level
4. **Difficulty Progression**: After 2 consecutive successes, increase difficulty (timer decreases)
5. **Completion**: Save metrics to Firestore, navigate back to child home

**Navigation Pattern** (Critical for async navigation):
```dart
// CORRECT: Capture Navigator before async operations
final navigator = Navigator.of(context);
await someAsyncOperation();
navigator.pushNamed('/route?param=value'); // Use query params, not arguments

// WRONG: Context becomes deactivated during async
await someAsyncOperation();
Navigator.pushNamed(context, '/route'); // Error: deactivated widget ancestor
```

**Loading Pattern** (Prevent setState during build):
```dart
@override
void initState() {
  super.initState();
  // Defer loading until after first frame
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _loadGame();
  });
}
```

**Layout Pattern** (Handle variable-length content):
```dart
// Use SingleChildScrollView for horizontal overflow
SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
    children: List.generate(wordLength, (i) => buildSlot(i)),
  ),
)
```

**Completion Guard** (Prevent premature finish state):
```dart
// Check totalWords > 0 to ensure game loaded before showing completion
if (viewModel.totalWords > 0 && viewModel.currentWordIndex >= viewModel.totalWords) {
  return CompletionScreen();
}
```

### Vocabulary Game Debugging Lessons

**Critical Bugs Fixed**:

1. **State Reset Bug**: `_isGameComplete` flag not reset between games
   - **Symptom**: Game immediately shows completion screen on second play
   - **Fix**: Reset all game state in `loadVocabularyGame()`:
   ```dart
   _correctAnswers = 0;
   _failedAttempts = 0;
   _consecutiveSuccesses = 0;
   _isGameComplete = false;
   _wordsMetrics.clear();
   ```

2. **Firestore Path Bug**: Repository tried to extract parentUid from childId using `split('_')`
   - **Symptom**: "Child document not found" error, metrics not saved
   - **Fix**: Pass `parentUid` as separate parameter to `saveVocabSessionLog()`
   ```dart
   Future<void> saveVocabSessionLog({
     required String parentUid, // ← Added parameter
     required String childId,
     // ...
   });
   ```

3. **Navigation Context Bug**: Context deactivated during async operations
   - **Symptom**: "Looking up deactivated widget's ancestor" error
   - **Fix**: Capture Navigator before async:
   ```dart
   final navigator = Navigator.of(context);
   await someAsyncOperation();
   navigator.pushNamed('/route'); // Use captured reference
   ```

4. **Layout Overflow Bug**: Drop zones exceeded screen width for long words
   - **Symptom**: RenderFlex overflow by 197+ pixels
   - **Fix**: Wrap Row in SingleChildScrollView:
   ```dart
   SingleChildScrollView(
     scrollDirection: Axis.horizontal,
     child: Row(children: dropZones),
   )
   ```

5. **Premature Completion Bug**: Game showed completion screen on load
   - **Symptom**: `0 >= 0` evaluated to true before game started
   - **Fix**: Use dedicated `_isGameComplete` flag instead of index comparison

6. **Achievement Screen Flash**: Completion screen disappeared immediately
   - **Symptom**: Screen visible for <100ms before navigation
   - **Fix**: 2-second delay before double-pop:
   ```dart
   await Future.delayed(const Duration(seconds: 2));
   Navigator.of(context)..pop()..pop(); // Close game + storybook
   ```

**Key Patterns**:
- **State reset**: Always reset completion flags when loading new game
- **Async navigation**: Capture Navigator before await, use query params in route strings
- **Layout overflow**: Use scrollable containers for variable-length content
- **Completion detection**: Use explicit boolean flags instead of index math
- **Multi-screen exit**: Chain pop operations for nested navigation

### AI Summary Implementation & Bug Fixes

**Critical Bugs Fixed During Implementation**:

1. **Firestore Timestamp Deserialization Error**
   - **Symptom**: "type 'Timestamp' is not a subtype of type 'DateTime?' in type cast"
   - **Root Cause**: `GameSummary.fromMap()` and `MetricsSnapshot.fromMap()` attempted direct casts of Firestore `Timestamp` objects to Dart `DateTime`
   - **Why It Failed**: Firestore stores timestamps as special Timestamp objects with seconds + nanoseconds; require `.toDate()` conversion
   - **Solution**: Added helper methods with proper type checking:
   ```dart
   static DateTime _parseGeneratedAt(dynamic value) {
     if (value == null) return DateTime.now();
     if (value is Timestamp) return value.toDate();  // ← KEY: Convert Timestamp
     if (value is DateTime) return value;
     return DateTime.now();
   }
   ```
   - **Files Modified**: `models/game_summary.dart`, `models/metrics_snapshot.dart`
   - **Lesson**: Always handle Firestore Timestamp conversion when deserializing DateTime fields

2. **Repository Parameter Propagation Bug**
   - **Symptom**: "Fetching 0 vocabulary game logs" when loading summaries
   - **Root Cause**: `getRecentVocabGameLogs()` attempted `childId.split('_')[0]` to extract parentUid
   - **Why It Failed**: childId is pure Firestore document ID (e.g., `QXplHislD51hEh5aikPP`), not a composite key with underscore
   - **Impact**: Firestore queries used incorrect path, returned 0 results
   - **Solution**: Added `parentUid` as explicit parameter to method signature across 3+ files
   ```dart
   // BEFORE (broken)
   Future<List<Map<String, dynamic>>?> getRecentVocabGameLogs(String childId, int limit);
   
   // AFTER (fixed)
   Future<List<Map<String, dynamic>>?> getRecentVocabGameLogs(String parentUid, String childId, int limit);
   ```
   - **Files Modified**: 
     - `lib/repositories/vocabulary_repository.dart` (3 method signatures)
     - `lib/repositories/firestore_vocabulary_repository.dart` (implementation + Firestore path)
     - `lib/repositories/firestore_game_summary_repository.dart` (call site in step 1)
     - `lib/services/vocabulary_difficulty_service.dart` (2 method call sites)
   - **Lesson**: Never assume composite keys; pass all required IDs explicitly

3. **BuildContext Deactivation in Async Dialogs**
   - **Symptom**: "Looking up a deactivated widget's ancestor is unsafe" when showing snackbar after async operation
   - **Context**: After dialog closes + async `generateSummary()` + try to show snackbar using dialog's context
   - **Why It Failed**: Dialog's context becomes invalid after `Navigator.pop()`, async gap makes it inaccessible
   - **Solution**: Capture `ScaffoldMessenger` from parent context BEFORE showing dialog
   ```dart
   void _generateNewSummary() {
     final scaffoldMessenger = ScaffoldMessenger.of(context); // ← Capture before dialog
     showDialog(
       context: context,
       builder: (dialogContext) => /* ... async operations ... */,
     );
     // After async completes, use captured instance
     scaffoldMessenger.showSnackBar(SnackBar(content: Text('Success!')));
   }
   ```
   - **Files Modified**: `lib/screens/game_summary_screen.dart`
   - **Lesson**: Capture UI-related objects from stable parent context before async operations in dialogs

**Implementation Pattern: 4-Step AI Pipeline**:

```dart
Future<GameSummary?> generateAndSaveSummary({...}) async {
  // STEP 1: Fetch recent game logs
  final gameLogs = await _vocabularyRepository.getRecentVocabGameLogs(
    parentUid, childId, gameLimit  // ← 3 parameters (fixed)
  );
  if (gameLogs == null || gameLogs.isEmpty) return null;
  
  // STEP 2: Aggregate metrics into MetricsSnapshot
  // Calculate: totalWords, averageAccuracy, difficultyProgression, totalTime
  final metricsSnapshot = _aggregateMetrics(gameLogs);
  
  // STEP 3: Generate AI summary via Gemini
  final summaryMap = await _geminiService.generateGameSummary(
    childName: childName,
    gameMetrics: gameLogs,
    language: language,
  );
  // Returns YAML parsed to Map with 3 sections: narrative, stats, recommendations
  
  // STEP 4: Save complete summary to Firestore
  await saveSummary(parentUid: parentUid, childId: childId, summary: summary);
  
  return summary;
}
```

**Critical Patterns for AI Summary**:

- **Firestore Timestamp Handling**: When deserializing DateTime fields from Firestore, always check type and use `.toDate()` for Timestamp objects
- **Parameter Propagation**: Pass all required IDs (parentUid, childId) explicitly through repository layers—never derive them
- **Async Context Safety**: Capture UI managers (ScaffoldMessenger, Navigator) before async operations in dialogs
- **Error Aggregation**: When loading dependencies in viewModel, batch them and provide meaningful error messages
- **YAML Parsing**: Use existing `_extractYamlFromResponse()` and `_parseYamlToMap()` helpers from GeminiService

### AI Summary Implementation

**Purpose**: On-demand AI analysis of vocabulary game metrics to provide parents with personalized learning insights about their children's progress.

**Files Created**:
- [lib/models/metrics_snapshot.dart](lib/models/metrics_snapshot.dart): Aggregated performance data
- [lib/models/summary_content.dart](lib/models/summary_content.dart): Structured AI response (3 sections)
- [lib/models/game_summary.dart](lib/models/game_summary.dart): Complete summary with metrics
- [lib/repositories/game_summary_repository.dart](lib/repositories/game_summary_repository.dart): Abstract interface
- [lib/repositories/firestore_game_summary_repository.dart](lib/repositories/firestore_game_summary_repository.dart): Firestore implementation
- [lib/view_models/game_summary_view_model.dart](lib/view_models/game_summary_view_model.dart): State management
- [lib/screens/game_summary_screen.dart](lib/screens/game_summary_screen.dart): UI for viewing summaries
- [lib/screens/parent_home.dart](lib/screens/parent_home.dart) (updated): Added child cards with summary buttons

**Data Flow**:

```
Parent clicks "Summary" on child card
    ↓
GameSummaryScreen loads (GameSummaryViewModel)
    ↓
GameSummaryRepository.generateAndSaveSummary()
    ├─ VocabularyRepository.getRecentVocabGameLogs(parentUid, childId, limit=10)
    ├─ _aggregateMetrics(gameLogs) → MetricsSnapshot
    │   └─ Calculate: avgAccuracy, totalWords, difficultyProgression
    ├─ GeminiService.generateGameSummary(childName, metrics, language)
    │   └─ YAML response with 3 sections:
    │       ├─ performance_stats (accuracy %, improvement, difficulty level)
    │       ├─ recommendations (focus areas, next skill steps)
    │       └─ narrative (personalized story of progress in child's language)
    ├─ Parse YAML → SummaryContent
    ├─ Create GameSummary object with content + metrics
    └─ Save to Firestore: users/{parentUid}/children/{childId}/summary_logs/{id}
    ↓
Display summary with 3 formatted sections + performance metrics
```

**Summary Sections** (displayed on [GameSummaryScreen](lib/screens/game_summary_screen.dart)):

1. **Narrative** (🎯 Progress Story)
   - Personalized 2-3 sentence message in child's language
   - Celebrates specific improvements
   - Example: "Zain, you're doing amazing with technical words! Your accuracy improved by 15% this week."

2. **Performance Stats** (📊)
   - Cards showing: Games completed, Words learned, Accuracy %, Practice time, Difficulty progression
   - Calculated from MetricsSnapshot aggregation

3. **Recommendations** (💡)
   - Bulleted focus areas based on performance gaps
   - Suggested word types to practice
   - Difficulty adjustment suggestions
   - Example: "Focus on action verbs • Try medium difficulty next • Practice 2x per day for faster progress"

**Model Serialization Pattern**:

```dart
// MetricsSnapshot: Aggregates data from 10 games
class MetricsSnapshot {
  final int totalGames;
  final int totalWords;
  final double averageAccuracy;
  final int startingDifficulty;    // Level at first game
  final int endingDifficulty;      // Level at last game
  final int totalDurationSeconds;
  final int correctWords;
  final int failedWords;
  
  String get difficultyProgression {
    if (endingDifficulty > startingDifficulty) return 'increasing';
    if (endingDifficulty < startingDifficulty) return 'decreasing';
    return 'stable';
  }
}

// SummaryContent: Structured YAML response from Gemini
class SummaryContent {
  final String performanceStats;
  final String recommendations;
  final String narrative;
  
  bool get isValid => performanceStats.isNotEmpty && 
                      recommendations.isNotEmpty && 
                      narrative.isNotEmpty;
}

// GameSummary: Complete summary stored in Firestore
class GameSummary {
  final String id;
  final String childId;
  final String childName;
  final String summaryText;           // narrative (shown on home screen)
  final SummaryContent? content;      // Full 3-section response
  final MetricsSnapshot? metricsSnapshot;
  final DateTime generatedAt;
  final int gameCount;                // How many games analyzed (default: 10)
}
```

**Firestore Structure**:

```
users/{parentUid}/
└─ children/{childId}/
   ├─ game_logs/                  # Existing vocab game metrics
   │   └─ {sessionId}
   └─ summary_logs/               # ← NEW: AI-generated summaries
       └─ {summaryId}
           ├─ child_id: string
           ├─ child_name: string
           ├─ summary_text: string (narrative for quick preview)
           ├─ content: {                # Full structured response
           │   └─ performance_stats, recommendations, narrative
           ├─ metrics_snapshot: {       # Aggregated stats
           │   └─ totalGames, totalWords, averageAccuracy, etc.
           ├─ generated_at: Timestamp
           ├─ period: string ("session", "daily", "weekly")
           └─ game_count: int
```

**GeminiService Integration** ([lib/services/gemini_service.dart](lib/services/gemini_service.dart)):

```dart
/// Generate game summary from metrics
Future<Map<String, dynamic>?> generateGameSummary({
  required String childName,
  required List<Map<String, dynamic>> gameMetrics,
  required String language,
}) async {
  // Aggregate metrics to provide context
  final totalWords = gameMetrics.fold<int>(0, (sum, m) => sum + (m['total_words'] as int? ?? 0));
  final avgAccuracy = gameMetrics.fold<double>(0, (sum, m) => sum + (m['accuracy_percentage'] as double? ?? 0)) / gameMetrics.length;
  
  final prompt = '''
Analyze this child's vocabulary game performance and provide structured feedback.
Child's Name: $childName
Language: $language
Games Played: ${gameMetrics.length}
Total Words Learned: $totalWords
Average Accuracy: ${avgAccuracy.toStringAsFixed(1)}%

IMPORTANT: Respond ONLY with YAML format (no markdown code blocks).

performance_stats: |
  - Performance summary and patterns
  - Improvements observed
  - Difficulty level assessment

recommendations: |
  - 2-3 specific focus areas
  - Suggested practice types
  - Frequency recommendations

narrative: |
  Write 2-3 sentences in $language as an encouraging message to $childName.
  Reference specific improvements and use age-appropriate tone.
''';

  // Call Gemini API
  final response = await http.post(...);
  
  // Extract YAML (use existing _extractYamlFromResponse() method)
  final yamlContent = _extractYamlFromResponse(response);
  
  // Parse YAML to map (use existing _parseYamlToMap() method)
  final summaryMap = _parseYamlToMap(yamlContent);
  
  return summaryMap;
}
```

**Repository Implementation** ([FirestoreGameSummaryRepository](lib/repositories/firestore_game_summary_repository.dart)):

```dart
Future<GameSummary?> generateAndSaveSummary({
  required String parentUid,
  required String childId,
  required String childName,
  required int gameLimit,  // Default: 10
}) async {
  // 1. Fetch recent game logs
  final gameLogs = await _vocabularyRepository.getRecentVocabGameLogs(parentUid, childId, gameLimit);
  if (gameLogs == null || gameLogs.isEmpty) return null;
  
  // 2. Aggregate metrics
  final metricsSnapshot = _aggregateMetrics(gameLogs);
  
  // 3. Get child's language
  final childDoc = await _firestore.collection('users')
    .doc(parentUid).collection('children').doc(childId).get();
  final language = childDoc['mother_tongue'] as String? ?? 'English';
  
  // 4. Call Gemini AI
  final summaryMap = await _geminiService.generateGameSummary(
    childName: childName,
    gameMetrics: gameLogs,
    language: language,
  );
  if (summaryMap == null) return null;
  
  // 5. Create content + summary objects
  final content = SummaryContent.fromYamlMap(summaryMap);
  final summary = GameSummary(
    id: 'summary_${DateTime.now().millisecondsSinceEpoch}',
    childId: childId,
    childName: childName,
    summaryText: content.narrative,  // For quick preview
    content: content,
    metricsSnapshot: metricsSnapshot,
    generatedAt: DateTime.now(),
    gameCount: gameLogs.length,
  );
  
  // 6. Save to Firestore
  await saveSummary(parentUid: parentUid, childId: childId, summary: summary);
  
  return summary;
}

/// Helper: Aggregate metrics from game logs
MetricsSnapshot _aggregateMetrics(List<Map<String, dynamic>> gameLogs) {
  int totalWords = 0, correctWords = 0, totalTime = 0;
  double totalAccuracy = 0;
  int minDifficulty = 3, maxDifficulty = 1;
  
  for (final log in gameLogs) {
    totalWords += log['total_words'] as int? ?? 0;
    correctWords += log['correct_words'] as int? ?? 0;
    totalAccuracy += log['accuracy_percentage'] as double? ?? 0;
    totalTime += log['total_duration_seconds'] as int? ?? 0;
    
    final startLevel = log['session_difficulty_start_level'] as int? ?? 2;
    final endLevel = log['session_difficulty_end_level'] as int? ?? 2;
    if (startLevel < minDifficulty) minDifficulty = startLevel;
    if (endLevel > maxDifficulty) maxDifficulty = endLevel;
  }
  
  return MetricsSnapshot(
    totalGames: gameLogs.length,
    totalWords: totalWords,
    averageAccuracy: (totalAccuracy / gameLogs.length).toDouble(),
    startingDifficulty: minDifficulty,
    endingDifficulty: maxDifficulty,
    totalDurationSeconds: totalTime,
    correctWords: correctWords,
    failedWords: totalWords - correctWords,
  );
}
```

**ViewModel Pattern** ([GameSummaryViewModel](lib/view_models/game_summary_view_model.dart)):

```dart
class GameSummaryViewModel extends ChangeNotifier {
  final GameSummaryRepository _repository;
  
  GameSummary? _summary;
  bool _isLoading = false;
  String? _errorMessage;
  
  GameSummary? get summary => _summary;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  
  /// On-demand summary generation
  Future<bool> generateSummary({
    required String parentUid,
    required String childId,
    required String childName,
    int gameLimit = 10,
  }) async {
    _setLoading(true);
    _clearError();
    
    try {
      final result = await _repository.generateAndSaveSummary(
        parentUid: parentUid,
        childId: childId,
        childName: childName,
        gameLimit: gameLimit,
      );
      
      if (result == null) {
        _setError('Failed to generate summary. Please try again.');
        return false;
      }
      
      _summary = result;
      notifyListeners();
      return true;
    } catch (e) {
      _setError('An error occurred: $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }
  
  /// Load cached summary from Firestore
  Future<bool> loadLatestSummary({
    required String parentUid,
    required String childId,
  }) async {
    _setLoading(true);
    _clearError();
    
    try {
      final result = await _repository.getLatestSummary(
        parentUid: parentUid,
        childId: childId,
      );
      
      if (result == null) {
        _setError('No summary found. Generate one first.');
        return false;
      }
      
      _summary = result;
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Failed to load summary');
      return false;
    } finally {
      _setLoading(false);
    }
  }
}
```

**Screen UI Pattern** ([GameSummaryScreen](lib/screens/game_summary_screen.dart)):

```dart
class GameSummaryScreen extends StatefulWidget {
  final String parentUid;
  final String childId;
  final String childName;
}

class _GameSummaryScreenState extends State<GameSummaryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<GameSummaryViewModel>().loadLatestSummary(
        parentUid: widget.parentUid,
        childId: widget.childId,
      );
    });
  }
  
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.childName}\'s Progress')),
      body: Consumer<GameSummaryViewModel>(
        builder: (context, viewModel, _) {
          // Loading state: Show spinner
          // Error state: Show error + retry button
          // Summary state: Show 3 sections + stats + "Generate New Summary" button
          
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSection('🎯 Progress Story', summary.content!.narrative),
                _buildStatsSection(summary.metricsSnapshot),
                _buildSection('💡 Recommendations', summary.content!.recommendations),
                ElevatedButton.icon(
                  onPressed: _generateNewSummary,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Generate New Summary'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
```

**ParentHome Integration** ([parent_home.dart](lib/screens/parent_home.dart)):

```dart
@override
void initState() {
  super.initState();
  _loadChildren();  // Fetch list of children
}

Widget _buildChildCard(ChildProfile child) {
  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(child.name, style: const TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold)),
              Text('View progress and insights'),
            ],
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => GameSummaryScreen(
                  parentUid: auth.currentUser!.uid,
                  childId: child.id!,
                  childName: child.name,
                ),
              ),
            ),
            icon: const Icon(Icons.assessment),
            label: const Text('Summary'),
          ),
        ],
      ),
    ),
  );
}
```

**Dependency Injection** ([main.dart](lib/main.dart)):

```dart
Provider<GameSummaryRepository>(
  create: (context) => FirestoreGameSummaryRepository(
    geminiService: context.read<GenerativeAIService>(),
    vocabularyRepository: context.read<VocabularyRepository>(),
  ),
),
ChangeNotifierProvider<GameSummaryViewModel>(
  create: (context) => GameSummaryViewModel(
    repository: context.read<GameSummaryRepository>(),
  ),
),
```

**Testing** (33 passing tests):
- [test/models/game_summary_test.dart](test/models/game_summary_test.dart): MetricsSnapshot, SummaryContent, GameSummary serialization
- [test/view_models/game_summary_view_model_test.dart](test/view_models/game_summary_view_model_test.dart): Loading, error handling, listener notifications

**Key Implementation Notes**:
- ✅ **On-demand only**: Parents control when summaries are generated, no background processing
- ✅ **Cached in Firestore**: Summaries stored under `summary_logs` for quick re-viewing
- ✅ **Language-aware**: AI response generated in child's native language
- ✅ **Error handling**: Graceful degradation if Gemini calls fail or no games exist
- ✅ **Non-blocking**: Async/await with proper loading UI feedback
- ✅ **Recent games only**: Analyzes last 10 games for relevance (configurable)
- ✅ **Follow patterns**: Matches existing MVVM + Repository + YAML-based generation patterns

### Chatbot Implementation

**Purpose**: Conversational preference-collection chatbot that updates an existing child's `mother_tongue`, `values`, `themes`, and `difficulty` fields via Gemini function calling. Parent accesses it per-child from the "Preferences" button on each child card in `ParentHome`.

**Files**:
- [lib/models/chat_message.dart](lib/models/chat_message.dart): `ChatMessage` model with `toContentMap()` for Gemini `contents` array
- [lib/services/chat_services.dart](lib/services/chat_services.dart): `ChatService(apiKey)` — direct Gemini HTTP, full conversation history, function calling
- [lib/repositories/chat_repository.dart](lib/repositories/chat_repository.dart): `ChatRepository` abstract + `GeminiChatRepository` implementation
- [lib/view_models/chat_view_model.dart](lib/view_models/chat_view_model.dart): `ChatViewModel` with `initChat(parentUid, childId)` reset pattern
- [lib/screens/chat_screen.dart](lib/screens/chat_screen.dart): Requires `parentUid` + `childId`; calls `initChat` in `initState` via `addPostFrameCallback`
- [lib/services/firestore_service.dart](lib/services/firestore_service.dart): `updateChildPreferences(parentUid, childId, prefs)` — merge-only update

**Function Calling Pattern**:

The service declares a single `save_child_preferences` function with 4 required fields. Gemini fires it atomically once all are gathered:

```dart
// ChatService returns a sealed response type
sealed class ChatResponse { const ChatResponse(); }
final class ChatTextResponse extends ChatResponse { final String text; ... }
final class ChatFunctionResponse extends ChatResponse {
  final Map<String, dynamic> preferences; // mother_tongue, values[], themes[], difficulty
  ...
}

// ChatViewModel handles both variants
if (response is ChatTextResponse) {
  _messages.add(ChatMessage(role: 'model', text: response.text));
} else if (response is ChatFunctionResponse) {
  await _repository.savePreferences(_parentUid, _childId, response.preferences);
  _preferencesSaved = true; // Shows saved banner, disables input
}
```

**System Prompt**: Asks one question at a time, covers exactly 4 topics (language → values → themes → difficulty), calls `save_child_preferences` immediately after the last field is confirmed — no further questions after that.

**State Reset Pattern**: `initChat(parentUid, childId)` clears `_messages`, resets `_preferencesSaved`, and seeds the opening greeting — safe to call for different children without state bleed.

**Firestore Path**: `users/{parentUid}/children/{childId}` — merge update, preserves name/dob/avatar and all other unrelated fields.

### Critical Development Patterns

#### **Repository Sanitization** (Common Bug Source)
When modifying Firestore repositories, **ensure all model fields are preserved**:

```dart
Map<String, dynamic> _sanitizeForFirestore(Map<String, dynamic> data) {
  final allowedKeys = {
    'id', 'title', 'pages', 'ready', 'priority', 'sessionType',
    'word_timings', // CRITICAL: Must include all model fields
    'outline', 'description', 'createdAt', 'updatedAt'
  };
  
  return Map.fromEntries(
    data.entries.where((entry) => allowedKeys.contains(entry.key))
  );
}
```

#### **Word Timing Integration Pattern**
For any audio-synchronized features:

```dart
// 1. Add WordTiming to model
class StoryPage {
  final List<WordTiming> wordTimings;
  // ... other fields
}

// 2. Use WordTimingService for calculations
final highlightedIndex = wordTimingService.findWordIndexAtTime(
  wordTimings, currentPositionMs
);

// 3. UI highlighting with RichText
RichText(
  text: TextSpan(
    children: words.asMap().entries.map((entry) {
      final isHighlighted = entry.key == highlightedWordIndex;
      return TextSpan(
        text: entry.value + ' ',
        style: TextStyle(
          backgroundColor: isHighlighted ? Colors.yellow : Colors.transparent,
        ),
      );
    }).toList(),
  ),
)
```

#### **Error Handling Pattern** (NO Fallback Stories)
When AI generation fails, gracefully degrade without creating poor-quality fallback content:

```dart
// 1. Repository throws exception on failure
Future<StoryModel?> generateNewStory(GamePreferences preferences) async {
  try {
    var story = await _genaiService.generateStory(...);
    return story;
  } catch (e) {
    Logger.error('Generation failed: $e');
    rethrow; // Let ViewModel handle it
  }
}

// 2. ViewModel catches and sets error state
Future<void> generateNewStory(...) async {
  try {
    var story = await _repository.generateNewStory(preferences);
    if (story == null) throw Exception('Story generation failed');
    // Success path
  } catch (e) {
    Logger.error('Exception: $e');
    _setError('Unable to generate story. Please try again.');
  }
}

// 3. Screen displays error and allows navigation
Consumer<StorybookViewModel>(
  builder: (context, viewModel, _) {
    if (viewModel.errorMessage != null) {
      Future.microtask(() {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(viewModel.errorMessage!)),
        );
        Navigator.pop(context);
      });
    }
    // ... render UI
  },
)
```

- **No fallback stories**: User sees honest error + snackbar
- **Atomic operations**: Either full story or none
- **Logging**: `FallbackStoryRepository.logGenerationFailure()` for analytics

#### **Async Navigation Pattern** (Critical for Multi-Step Operations)
When navigating after async operations, **always capture Navigator before the async call**:

```dart
// CORRECT: Capture Navigator reference before async
Widget build(BuildContext context) {
  return ElevatedButton(
    onPressed: () async {
      final navigator = Navigator.of(context); // ← Capture before async
      
      final result = await someAsyncOperation();
      
      // Use captured navigator, not context
      navigator.pushNamed('/route?param=$result');
    },
    child: Text('Next'),
  );
}

// WRONG: Context becomes deactivated during async
Widget build(BuildContext context) {
  return ElevatedButton(
    onPressed: () async {
      final result = await someAsyncOperation();
      
      // ERROR: Looking up deactivated widget's ancestor
      Navigator.pushNamed(context, '/route'); // ✗ Fails
    },
    child: Text('Next'),
  );
}
```

**Route Parameters**: Use query strings in route names, not arguments Map:
```dart
// CORRECT: Query parameters in route string
navigator.pushNamed('/vocabulary_game?childId=$childId&sessionId=$sessionId&difficulty=$level');

// WRONG: Arguments map (won't work with onGenerateRoute)
navigator.pushNamed('/vocabulary_game', arguments: {'childId': childId}); // ✗
```

**Defer Initial Loading**: Use `addPostFrameCallback` to prevent setState during build:
```dart
@override
void initState() {
  super.initState();
  // Defer until after first frame to avoid setState during build
  WidgetsBinding.instance.addPostFrameCallback((_) {
    _loadData();
  });
}
```

#### **YAML-Based Content Generation** (Phase 5)
All story outline and narrative generation uses YAML format for robust Unicode support:

```dart
// 1. Generation prompts request YAML with literal block scalars (|)
// Example for narrative text:
Prompt: "Generate story narrative as YAML: ... text: | [multiline text here]"

// 2. Multi-pattern YAML extraction handles API response variations
String? _extractYamlFromResponse(String response) {
  // Pattern 1: Standard ```yaml...``` fence (case-insensitive, extra backticks)
  // Pattern 2: Generic ``` ``` fences with yaml cleanup
  // Pattern 3: Regex fence marker removal
  // Pattern 4: Returns null (never returns fence markers)
}

// 3. Type-safe YAML→Dart conversion
Map<String, dynamic>? _parseYamlToMap(String yamlContent) {
  final yamlData = loadYaml(yamlContent); // Loads YamlMap/YamlList
  return _convertYamlToDart(yamlData); // Converts to Dart Map/List recursively
}

// 4. Literal block scalars prevent quote escaping issues
text: |
  "Hai!" seru Kiko dengan antusias.
  'Jantung Hutan' bersinar terang.
```

**Why YAML over JSON?**
- ✅ JSON structured output breaks with non-ASCII scripts (Malay, Arabic)
- ✅ YAML literal block scalars (|) safely handle quotes without escaping
- ✅ Simpler parsing for natural language text
- ✅ Graceful fallback: 4-pattern extraction handles API response variations
- ✅ Full Unicode support: No escaping issues with any language

**Test Coverage** (76+ tests):
- 25+ StoryOutline model tests
- 48+ CharacterDescription model tests  
- 4 YAML parsing tests (Malay/Arabic, quotes, edge cases)

#### **AI Content Generation Workflow**
For extending content generation:

1. **Outline First**: Always generate `StoryOutline` before content
2. **YAML Format**: Use prompts requesting YAML with literal block scalars (`|`) for text
3. **Parallel Processing**: Use multiple API keys for concurrent operations
4. **Character Consistency**: Maintain `CharacterDescription` across pages
5. **Extract & Parse**: Use `_extractYamlFromResponse()` → `_parseYamlToMap()` → validate types
6. **Error Handling**: Throw exceptions on parse failures—ViewModel handles UI feedback, no fallbacks
7. **Caching**: Store intermediate results to prevent regeneration

### Adding New Features

1. **Model**: Create `lib/models/feature.dart` with `fromMap`/`toMap`
2. **Service**: Create `lib/services/feature_service.dart` for external integrations
3. **Repository Interface**: Create `lib/repositories/feature_repository.dart`
4. **Repository Impl**: Create `lib/repositories/firestore_feature_repository.dart`
5. **ViewModel**: Create `lib/view_models/feature_view_model.dart` extending `ChangeNotifier`
6. **Screen**: Create `lib/screens/feature_screen.dart` using `Consumer<FeatureViewModel>`
7. **Register**: Add providers in `main.dart` in order: Service → Repository → ViewModel
8. **Test**: Create comprehensive test coverage following existing patterns

### Firebase Emulator Setup

**Required** for local development to avoid cloud costs:

```bash
# Initialize (if not done)
firebase init emulators

# Start with data import
firebase emulators:start --import=emulator_data

# Export data after testing
firebase emulators:export emulator_data_backup
```

**Emulator Configuration** (firebase.json):
- Auth: localhost:9099
- Firestore: localhost:8080  
- Storage: localhost:9199
- Functions: localhost:5001