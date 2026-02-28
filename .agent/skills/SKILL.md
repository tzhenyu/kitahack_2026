---
description: 'Instructions for building the Jambat System — a Flutter/Dart family engagement app with AI-powered content generation, following official Dart/Flutter best practices.'
applyTo: '**/*.dart'
---

# Jambat System — Project Skill Guide

This skill document covers **project-specific architecture, module specifications, and coding standards** for the Jambat System. It combines the app's flow and task definitions with Dart/Flutter best practices.

---

## Project Overview

**Jambat** is a family engagement app built with **Flutter + Firebase + Gemini AI**. It operates in two modes:

- **Parent Mode** — Onboarding, preferences, child activity summaries, and bonding sessions.
- **Child Mode** — Location-aware, AI-generated educational games (stories, puzzles, draw & guess).

A PIN secures the switch from Child → Parent mode.

### Tech Stack

| Layer       | Technology                                      |
|-------------|--------------------------------------------------|
| Frontend    | Flutter (Dart)                                   |
| Auth        | Firebase Authentication                          |
| Database    | Cloud Firestore                                  |
| Storage     | Firebase Cloud Storage (drawings)                |
| AI          | Google Gemini API (text generation + vision)      |
| Location    | Google Places API + device GPS                   |
| Navigation  | `go_router`                                      |
| State       | MVVM with `ChangeNotifier` ViewModels            |
| DI          | `provider` package                               |

### Project Structure

```
jambat/lib/
├── main.dart
├── firebase_options.dart
├── models/            # Immutable data models
├── repositories/      # Data access (Firestore, APIs)
├── services/          # External service wrappers (Gemini, Places, Auth)
├── screens/           # UI views (widgets)
├── theme/             # AppColors, AppTheme (Calm Sky design system)
└── view_models/       # ViewModels (ChangeNotifier)
```

---

## App-Wide Design System — "Calm Sky" Theme

> [!IMPORTANT]
> **Every screen in Jambat must follow this design system.** This ensures a cohesive, low-stimulation experience across the entire app for both children and parents.

### Design Philosophy

1. **Low stimulation** — No bright/saturated/neon colors. Every color is muted and soft, appropriate for young children and calming for parents.
2. **Google-like simplicity** — Generous whitespace, one primary action per screen, no visual clutter. Inspired by Google's clean login aesthetic.
3. **Rounded, warm shapes** — Pill-shaped buttons, rounded cards (`borderRadius: 16–24`), soft drop shadows.
4. **Lightweight SVG Animations** — Use vector animations (e.g., Lottie or Rive) for buttery-smooth, scalable graphics that don't drain the battery. Animations must be slow, ambient, and looping (e.g., gently drifting clouds, softly breathing characters). **Zero rapid movements, flashing, or bouncing.** Keep transition `duration` ≥ 300ms for gentleness.
5. **Immersive layouts** — No default `AppBar`. Use full-screen gradient backgrounds with custom back navigation where needed.
6. **Sky metaphor** — Day sky (light screens), dusk sky (warm screens), night sky (optional dark mode). The app should feel like looking up at a gentle sky.

### Color Palette

| Token             | Hex       | Dart Constant          | Usage                                    |
|-------------------|-----------|------------------------|------------------------------------------|
| Sky Morning       | `#E8F0FE` | `AppColors.skyMorning` | Default background, surfaces             |
| Sky Day Blue      | `#A8C8E8` | `AppColors.skyDayBlue` | Gradient top, primary accent             |
| Sky Dusk          | `#F5D5C8` | `AppColors.skyDusk`    | Gradient bottom, warm accent             |
| Sky Night Navy    | `#2C3E6B` | `AppColors.skyNightNavy` | Primary text, headings, logo           |
| Sky Twilight      | `#7B8DAA` | `AppColors.skyTwilight`| Secondary text, hints, subtle labels     |
| Sky Cloud         | `#FFFFFF` | `AppColors.skyCloud`   | Cards, buttons, input fields             |
| Sky Lavender      | `#D4C5E2` | `AppColors.skyLavender`| Loading indicators, disabled states      |
| Sky Error         | `#C97B7B` | `AppColors.skyError`   | Error text, error borders (muted red)    |
| Sky Success       | `#7BC97B` | `AppColors.skySuccess` | Success messages (muted green)           |

### Standard Gradient

Use this gradient as the background for all full-screen layouts:

```dart
decoration: BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      AppColors.skyDayBlue,
      AppColors.skyMorning,
      AppColors.skyDusk,
    ],
    stops: [0.0, 0.5, 1.0],
  ),
),
```

### Typography

- **Headings** — `skyNightNavy`, `FontWeight.w600`, size 24–32
- **Body text** — `skyNightNavy`, `FontWeight.w400`, size 14–16
- **Secondary/captions** — `skyTwilight`, `FontWeight.w400`, size 12–14
- **Font family** — System default (Roboto on Android, SF Pro on iOS). No custom fonts required.

### UI Component Standards

| Component          | Style                                                      |
|--------------------|-------------------------------------------------------------|
| **Primary Button** | White pill, thin grey border, subtle elevation (2), rounded 24 |
| **Text Button**    | `skyTwilight` color, no background                         |
| **Input Fields**   | Rounded outline border (`skyTwilight`), filled `skyCloud`, rounded 12 |
| **Cards**          | `skyCloud` background, rounded 16, elevation 1, no hard borders |
| **Loading**        | `CircularProgressIndicator` in `skyLavender`               |
| **Error messages** | `skyError` text, or snackbar with `skyError` background    |
| **PIN dots**       | Circular, filled = `skyNightNavy`, unfilled = `skyLavender` border |
| **Icons**          | `skyTwilight` for secondary, `skyNightNavy` for primary    |

### Screen Layout Pattern

Every screen should follow this general structure:

```dart
Scaffold(
  body: Container(
    decoration: BoxDecoration(gradient: AppColors.skyGradient),
    child: SafeArea(
      child: // Screen content with generous padding (24–32)
    ),
  ),
)
```

### Error & Loading State Rules

- **Loading** — Replace the primary action button with a centered `CircularProgressIndicator` in `skyLavender`. Never freeze the UI.
- **Errors** — Show a `SnackBar` with `skyError` background or inline text in `skyError`. Use friendly language ("Something went wrong" not "Error 500").
- **Empty states** — Gentle SVG illustration or text in `skyTwilight`, never a blank screen.

---

## Application Flow (from `references/flow.md`)

```mermaid
graph LR
    Start --> Login
    Login -->|Parent| ParentWorkflow
    Login -->|Child| ChildWorkflow

    subgraph ParentWorkflow
      Chatbot_Onboarding --> Summary_Dashboard
      Chatbot_Onboarding --> Interaction_Bonding
    end

    subgraph ChildWorkflow
      Location_Logic --> Content_Manager --> Gaming_Module
    end
```

### Key Flow Rules

1. **Authentication** → Firebase Auth. On failure, stop.
2. **Mode Selection** → Default to last-used mode or Child Mode. PIN required to switch Child → Parent.
3. **Parent path** → Profile check → Chatbot onboarding (if needed) → Summary + Interaction modules run in parallel.
4. **Child path** → Location check (one-shot) → Content Manager (smart buffer) → Gaming Module (render + capture).
5. **Fallbacks** — Every external call (Gemini, Google Places, network) must have an offline/error fallback.

---

## Module Specifications (from `references/task.md`)

### Module 1 — Login Module (Client-Side)

- **Responsibility:** Authentication and session state management.
- **Key Logic:**
  - Authenticate with Firebase Auth.
  - Maintain local `isChildMode` boolean state.
  - Default to last-used mode or Child Mode.
  - PIN-gated switch from Child → Parent.
- **Inputs:** Credentials, mode-switch request, PIN.
- **Outputs:** Firebase Auth Token, `isChildMode` state.
- **Error Handling:** Show messages for auth failure or incorrect PIN.

### Module 2 — Chatbot Module (Parent Workflow)

- **Responsibility:** User onboarding and preference profiling.
- **Key Logic:**
  - Check if profile is new or needs update.
  - Collect: Mother Tongue, Moral Values, Trip plans.
  - Demo Loop: Generate sample session via Gemini → parent approves or regenerates.
  - On approval: generate 3-session "Starting Buffer" → save to Firestore.
- **Inputs:** Profile data, trip data, parent feedback.
- **Outputs:** `users/{uid}/profile` doc, `users/{uid}/generated_sessions` collection.
- **Error Handling:** Handle network/AI timeouts during demo generation.

### Module 3 — Location Logic (Child Workflow)

- **Responsibility:** Context awareness.
- **Key Logic:**
  - One-shot check at startup (conserve battery).
  - Pre-flight: check Internet + GPS permissions.
  - Query Google Places API → determine venue type.
- **Inputs:** GPS coordinates, network state.
- **Outputs:** `context_tag` string (e.g., "restaurant", "general").
- **Error Handling:** No Internet/GPS/API failure → fallback to "general".

### Module 4 — Content Manager ("Smart Buffer")

- **Responsibility:** Content orchestration, generation, and queue management.
- **Key Logic:**
  - Monitor `generated_sessions` where `status == 'ready'`.
  - **Priority Injection:** If context ≠ "general" or today == trip date → generate tailored content, insert at index 1 (zero-latency strategy).
  - **Buffer Refill:** If count < 3 and no special context → background Gemini call with difficulty from past metrics, mix of Active/Passive types.
  - **Emergency Mode:** Buffer empty → blocking "Loading" screen, force-generate 1 session.
- **Inputs:** Parent preferences, trip schedule, past game logs, location context.
- **Outputs:** New session documents in Firestore (priority 1 or 2), next session object.

### Module 5 — Gaming Module (Child Workflow)

- **Responsibility:** Rendering, interaction, and data capture.
- **Key Logic:**
  - Set device volume ("Soft Lock").
  - Render UI by session type: Storybook / Puzzle / Draw & Guess.
  - **Draw & Guess:** Capture bitmap → Gemini Vision for guessing/feedback → upload to Cloud Storage.
- **Inputs:** Session content, child interactions (touches, drawing strokes).
- **Outputs:** UI feedback (animations/sound), game log (engagement score, duration), drawing image URL.
- **Error Handling:** No internet during drawing → generic "Good job!" + local save.

### Module 6 — Summary Module (Parent Workflow)

- **Responsibility:** Reporting and actionable insights.
- **Key Logic:**
  - Fetch `game_logs` from Firestore.
  - Aggregate metrics (e.g., "Total Focus Time", "Favorite Themes") and visualize them progressively. Use lightweight, clear illustrations/charts to show trends.
  - Generate actionable insights (e.g., "Ali is highly engaged during puzzles," "Try reading a short story next time").
  - Display gallery of child's artwork to foster conversation.
- **Inputs:** `users/{uid}/game_logs` collection.
- **Outputs:** Insightful dashboard widgets with clear, digestible data visualizations for the parent.

### Module 7 — Interaction Module (Parent Workflow)

- **Responsibility:** Facilitating human connection.
- **Key Logic:**
  - Analyze recent topics played by child.
  - Generate conversation starters (e.g., "Ask Ali about the tiger he drew…").
  - UX check: "Put down your phone".
  - Request Android DND permission → 15-min countdown timer.
- **Inputs:** Recent session topics, parent confirmation.
- **Outputs:** Talking points list, active timer UI, system DND state.
- **Error Handling:** DND denied → warn user but proceed.

---

## Firestore Data Model

```
users/{uid}/
├── profile              # Mother tongue, values, trip plans
├── generated_sessions/  # Smart buffer queue
│   └── {sessionId}      # status: ready|used, priority: 1|2, type, content
└── game_logs/           # Child interaction logs
    └── {logId}          # engagement_score, duration, drawing_url, topic, timestamp
```

---

## Development Guidelines

### Architecture (MVVM + Repository Pattern)

> [!IMPORTANT]
> Follow Flutter's recommended MVVM + Repository architecture. Keep widgets "dumb".

- **Models** (`lib/models/`) — Immutable data classes. Use `freezed` or manual `copyWith`.
- **Repositories** (`lib/repositories/`) — Abstract classes + Firestore/API implementations. Single source of truth for data.
- **Services** (`lib/services/`) — Wrappers for Firebase Auth, Gemini API, Google Places.
- **ViewModels** (`lib/view_models/`) — `ChangeNotifier` subclasses. All logic lives here, not in widgets.
- **Screens** (`lib/screens/`) — Pure UI. Only simple conditionals, animations, and routing.

### Naming Conventions

| Type        | Pattern               | Example                 |
|-------------|------------------------|-------------------------|
| ViewModel   | `XxxViewModel`        | `LoginViewModel`        |
| Screen      | `XxxScreen`           | `HomeScreen`            |
| Repository  | `XxxRepository`       | `UserRepository`        |
| Service     | `XxxService`          | `GeminiService`         |
| Model       | Noun                  | `GameLog`, `Session`    |
| Files       | `snake_case.dart`     | `login_view_model.dart` |

### Dependency Injection

Use the `provider` package. Register services and repositories at the app root and inject them into ViewModels.

### Navigation

Use `go_router`. Define routes declaratively. Handle Parent/Child mode branching via redirect guards.

### Error Handling Patterns

Every external call must follow this pattern:

```dart
try {
  final result = await externalService.call();
  // handle success
} catch (e) {
  // fallback behavior — never leave user stuck
  // log error for debugging
}
```

Specific fallback rules:
- **Gemini AI failure** → Show cached/generic content or "Good job!" message.
- **Google Places failure** → Default to `context_tag = "general"`.
- **Network unavailable** → Offline mode with locally cached sessions.

### Unidirectional Data Flow

```
User Action → ViewModel → Repository/Service → Firestore/API
                ↓
            UI Update ← ViewModel (notifyListeners)
```

Data updates flow **only** from data layer to UI. User interactions are sent to the data layer for processing.

---

## Git & PR Workflow

> [!CAUTION]
> **Never merge pull requests.** Only create PRs via `gh pr create`. The user will review and merge PRs personally. Do not run `gh pr merge` or push directly to protected branches.

---

## Effective Dart — Quick Reference

### Style

- Types & Extensions: `UpperCamelCase`.
- Packages, directories, files: `lowercase_with_underscores`.
- Variables, functions, parameters: `lowerCamelCase`.
- Constants: `lowerCamelCase` (preferred).
- Place `dart:` imports before `package:` imports before relative imports.
- Format with `dart format`. Prefer lines ≤ 80 chars.
- Use curly braces for all flow control.

### Documentation

- Use `///` for doc comments. Start with a single-sentence summary.
- Write doc comments for all public APIs.

### Usage

- Prefer `async`/`await` over raw futures.
- Use collection literals. Don't use `.length` for emptiness checks.
- Use interpolation for string composition.
- Initialize fields at declaration. Use `final` for read-only fields.
- Use `;` for empty constructor bodies. Don't use `new`.
- Avoid catches without `on` clauses. Use `rethrow`.

### Design

- Prefer making declarations private.
- Override `hashCode` when overriding `==`.
- Use `Future<void>` for async methods with no return value.
- Avoid positional boolean parameters.
- Use inclusive start, exclusive end for ranges.

### Testing

- Unit test every Service, Repository, and ViewModel.
- Widget test every Screen, especially routing and DI.
- Write fakes for external dependencies (Gemini, Firestore, Places API).