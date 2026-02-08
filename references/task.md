# Jambat System - Module Specification & Task List

This document outlines the technical specifications for each module in the Jambat System, derived from the integrated activity diagram (`flow.md`). It serves as a checklist for development.

## 1. Login Module (Client-Side)
**Responsibility:** Authentication and Session State Management.

*   **Logic:**
    *   Authenticate user with Firebase Auth.
    *   **State Management:** Maintain a local "App Mode" state (`Parent` vs `Child`).
    *   **Mode Switching:**
        *   Default to last used mode or `Child Mode`.
        *   **Secure Exit:** Require a PIN to switch from `Child` -> `Parent`.
    *   **Exception Handling:** Show error messages for Auth failures or Incorrect PIN.

*   **Input:**
    *   User Credentials (Email/Password).
    *   User Action (Switch Mode request).
    *   PIN Entry.

*   **Output:**
    *   Valid Firebase Auth Token.
    *   Boolean State: `isChildMode`.

---

## 2. Chatbot Module (Parent Workflow)
**Responsibility:** User Onboarding and Preference Profiling.

*   **Logic:**
    *   Check if the profile is new or needs updates.
    *   Collect structured data (Values, Language) and unstructured data (Trip plans).
    *   **Demo Loop:** Call Gemini API to generate a sample session. Display to parent for approval/refinement.
    *   **Initialization:** Upon approval, generate the initial "Starting Buffer" (3 sessions) and save to Firestore.
    *   **Exception Handling:** Handle Network/AI timeouts during the demo generation.

*   **Input:**
    *   Profile Data: Mother Tongue, Moral Values (e.g., Kindness).
    *   Trip Data: Date, Location (e.g., "Ipoh, Dec 25").
    *   Parent Feedback: "Approve" or "Regenerate".

*   **Output:**
    *   Firestore Document: `users/{uid}/profile`.
    *   Firestore Collection: Initial `users/{uid}/generated_sessions`.

---

## 3. Location Logic (Child Workflow)
**Responsibility:** Context Awareness.

*   **Logic:**
    *   **One-Shot Check:** Execute only once at app startup to conserve battery/cost.
    *   **Pre-flight:** Check for Internet connection and GPS permissions.
    *   **API Call:** Query Google Places API to determine the venue type (e.g., "Restaurant", "Park").
    *   **Exception Handling:**
        *   No Internet/GPS -> Fallback to "General".
        *   API Failure -> Fallback to "General".

*   **Input:**
    *   Device GPS Coordinates.
    *   Network Connectivity State.

*   **Output:**
    *   Context String: `context_tag` (e.g., "restaurant", "general", "home").

---

## 4. Content Manager ("Smart Buffer" System)
**Responsibility:** Content Orchestration, Generation, and Queue Management.

*   **Logic:**
    *   **Queue Check:** Monitor `generated_sessions` where `status == 'ready'`.
    *   **Priority Injection (Context Aware):**
        *   IF `ContextString != 'General'` OR `Today == TripDate`:
        *   Trigger Background Gemini Call.
        *   Generate tailored content.
        *   **Insert at Index 1** (Priority 1) so it plays *after* the current ready session (Zero Latency strategy).
    *   **Buffer Refill:**
        *   IF `count < 3` AND `!SpecialContext`:
        *   Trigger Background Gemini Call (Generic content).
        *   Use **Past Metrics** to adjust difficulty.
        *   Ensure a mix of Active (Game) vs Passive (Story) types.
    *   **Emergency Mode:** If buffer is typically empty (0), force a blocking "Loading" screen to generate content immediately.

*   **Input:**
    *   Parent Preferences (Firestore).
    *   Trip Schedule.
    *   Past Game Logs (Engagement Score).
    *   Real-time Location Context (from Module 3).

*   **Output:**
    *   New Session Documents in Firestore (`priority: 1` or `2`).
    *   Next Session Object for playback.

---

## 5. Gaming Module (Child Workflow)
**Responsibility:** Rendering, Interaction, and Data Capture.

*   **Logic:**
    *   **Environment Control:** Set device volume to a specific level ("Soft Lock").
    *   **Rendering:** Display UI based on session type (Storybook / Puzzle / Draw & Guess).
    *   **AI Vision (Draw & Guess):**
        *   Capture bitmap of child's drawing.
        *   Send byte stream to Gemini API for "Guessing" and "Feedback".
        *   **Upload:** Save image to Cloud Storage for Parent Summary.
    *   **Exception Handling:**
        *   No Internet during Drawing -> Fallback to generic "Good job!" and local save.

*   **Input:**
    *   Session Content (Story Text, Image URLs).
    *   Child Interactions (Touches, Drag-and-drop, Drawing strokes).

*   **Output:**
    *   Child Feedback (UI Animations/Sound).
    *   Game Log: Engagement Score (% completed), Duration.
    *   Artifact: Drawing Image URL (saved to Firestore).

---

## 6. Summary Module (Parent Workflow)
**Responsibility:** Reporting and Awareness.

*   **Logic:**
    *   Fetch `game_logs` from Firestore.
    *   Aggregate metrics (e.g., "Total Focus Time").
    *   Display a gallery of child's artwork.

*   **Input:**
    *   Firestore Collection: `users/{uid}/game_logs`.

*   **Output:**
    *   Dashboard Widgets.

---

## 7. Interaction Module (Parent Workflow)
**Responsibility:** Facilitating Human Connection.

*   **Logic:**
    *   Analyze recent topics played by the child.
    *   Generate conversation starters ("Ask Ali about the tiger he drew...").
    *   **Commitment:** UX check "Put down your phone".
    *   **DND:** Request Android "Do Not Disturb" permission.
    *   **Timer:** Run a comprehensive 15-min countdown.
    *   **Exception Handling:** If DND denied, warn user but proceed.

*   **Input:**
    *   Recent Session Topics.
    *   Parent Confirmation.

*   **Output:**
    *   Talking Points List.
    *   Active Timer UI.
    *   System DND State change.
