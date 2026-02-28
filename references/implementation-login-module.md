Implementation: Login Module

Overview
- Implemented Google Sign-In based login and parent/child persona branching.
- AppConfig (`users/{uid}/settings/app_config`) is read/written to determine `last_mode`, `is_new_user`, and `account_created_at` (server timestamp on initial write).
- PIN remains stored on-device (per requirement). PIN setup/validation UI exists.
- Added explicit detach/error route and persisted `last_mode` when switching modes.

Key Behaviors
- Sign-in flow (Google only):
  - On successful sign-in, the app fetches `app_config`.
  - If no `app_config` exists → create default (`last_mode: parent`, `is_new_user: true`, `account_created_at` set server-side) and navigate to `/onboarding`.
  - If `app_config` exists → branch to `/select_child` when `last_mode == 'child'`, otherwise `/parent`.
  - `last_mode` value is updated in Firestore on navigation.
- Onboarding: after creating a child, `is_new_user` is set to `false` and `last_mode` set to `parent`.
- ParentHome: before navigating to child selection, `last_mode` is set to `child`.
- ChildHome: sets `last_mode` to `child` on open and provides an action to switch back to parent mode, which updates `last_mode` to `parent` and navigates to `ParentHome`.
- Detach/error flow: `DetachScreen` available at route `/detach` (simple UI to return to login).

Files Added/Modified
- Added:
  - `jambat/lib/screens/detach_screen.dart`
- Modified/Created (high-level):
  - `jambat/lib/main.dart` — Firebase init, route registration (added `/detach`).
  - `jambat/lib/services/auth_service.dart` — Google Sign-In helper.
  - `jambat/lib/services/firestore_service.dart` — `getAppConfig`, `setAppConfig` (writes server timestamp when needed), child/profile helpers.
  - `jambat/lib/models/app_config.dart` — model parsing for `Timestamp` and `toMap`.
  - `jambat/lib/screens/login_screen.dart` — sign-in, fetch/seed `app_config`, persona branching.
  - `jambat/lib/screens/onboarding_screen.dart` — create child and update `app_config` post-onboarding.
  - `jambat/lib/screens/pin_screen.dart`, `.../pin_setup_screen.dart` — PIN UI; PIN stored only on-device.
  - `jambat/lib/screens/parent_home.dart` — persist `last_mode` before switching to child selection.
  - `jambat/lib/screens/child_home.dart` — persist `last_mode`, switch-to-parent action.

Testing / How to verify manually
1. Ensure `google-services.json` is present and Firestore exists in your Firebase project (or emulator running). Use the emulator in debug mode (`main.dart` detects and routes emulator host for Android). 
2. Run the app on Android emulator:

```bash
cd jambat
flutter run
```

3. Sign in with Google.
   - New user: should be redirected to `Onboarding` to create a child; afterwards, you return to Parent Home.
   - Existing user: should be routed to `Parent Home` or to child selection based on `last_mode` stored in Firestore.
4. From `Parent Home` press "Switch to Child Mode (select)" — this sets `last_mode` to `child` and opens child selection.
5. Open a child; `ChildHome` sets `last_mode` to `child` and AppBar action lets you switch back to parent (updates `last_mode` to `parent`).

Notes and Remaining Items
- `parent_pin` is intentionally not stored in Firestore (PIN remains on-device). If you want it mirrored to `app_config`, I can implement secure hashing and optional sync.
- Detach flow is a UI route; there is no automatic global error-to-detach wiring yet. I can wire critical error points to navigate to `/detach` if you want.
- Tests/Seed: no automated tests or seed helper added yet — recommended for CI/emulator-based verification.

Next recommended tasks
- Wire critical error handlers to `/detach` (optionally add logging/telemetry before detach).
- Add a small seed helper (`FirestoreService.seed()`) for manual testing and integration tests using the Firebase emulator.
- Add integration tests for: sign-in → onboarding → create child → select child → switch modes.

If you'd like, I can implement any of the "Next recommended tasks" now — tell me which one to start with.