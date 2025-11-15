Of course. Here is a comprehensive, phased to-do list in Markdown for creating the native iOS app with an offline-first approach, using WatermelonDB and Supabase for authentication.

This plan assumes your backend is in its current state, which is well-prepared for this architecture.

---

# Native iOS App Development Plan: Offline-First with WatermelonDB & Supabase

This document outlines the phased development plan for the Ziro.fit native iOS application. The core architecture is **offline-first**, treating the local database as the primary source of truth and synchronizing with the backend when a network connection is available.

## Key Principles

*   **Offline-First:** The app must be fully functional without an internet connection. All data creation, updates, and deletions will happen on the local database first.
*   **Reactive UI:** The UI will be built using SwiftUI and will reactively update based on changes in the local WatermelonDB database. There will be no manual state management for server data.
*   **Single Source of Truth:** WatermelonDB is the single source of truth for all application data. The UI reads from it, and user actions write to it.
*   **Incremental Synchronization:** All data exchange with the backend will be handled by a central `SyncService` that calls the `/api/sync/pull` and `/api/sync/push` endpoints.

---

## Phase 0: Project Setup & Foundation

**Goal:** Establish a solid foundation for the project, including the development environment, core dependencies, and database schema.

*   `[ ]` **1. Environment Setup:**
    *   `[ ]` Create a new Xcode project using Swift and SwiftUI.
    *   `[ ]` Set up Swift Package Manager (SPM) for dependency management.
    *   `[ ]` Configure build environments (Debug, Release) with `.xcconfig` files for managing environment variables (Supabase URL, Anon Key).

*   `[ ]` **2. Dependency Installation:**
    *   `[ ]` Add the official **Supabase Swift SDK** via SPM for authentication.
    *   `[ ]` Add the **WatermelonDB** library via SPM.

*   `[ ]` **3. Local Database Schema:**
    *   `[ ]` Analyze the `prisma/schema.prisma` file from the backend codebase.
    *   `[ ]` Create the WatermelonDB schema in `src/db/schema.js`. Define all required tables, mirroring the Prisma schema.
        *   *Initial tables:* `users`, `clients`, `workout_sessions`, `exercises`, `workout_templates`, `client_exercise_logs`, etc.
        *   **Important:** Ensure column names match the `snake_case` format returned by the sync API.
    *   `[ ]` Create WatermelonDB model files (e.g., `Client.js`, `WorkoutSession.js`) for each table in the schema.

*   `[ ]` **4. Project Structure:**
    *   `[ ]` Establish a clean folder structure:
        *   `/App` (Main entry point)
        *   `/Models` (WatermelonDB models)
        *   `/Database` (Schema definition, migrations)
        *   `/Views` (SwiftUI views, broken down by feature)
        *   `/ViewModels` (State and logic for views)
        *   `/Services` (Networking, Authentication, Synchronization)

---

## Phase 1: Core Authentication & Synchronization

**Goal:** Implement a fully functional authentication flow and the core sync engine. The app should be able to log in, fetch initial data, and work offline from the start.

*   `[ ]` **1. Authentication Service:**
    *   `[ ]` Create an `AuthService.swift` to handle all interactions with the Supabase SDK.
    *   `[ ]` Implement `signIn(email:password:)`, `signUp(...)`, and `signOut()` methods.
    *   `[ ]` Implement a global session manager that listens for Supabase auth state changes and makes the user session available throughout the app (e.g., via an `EnvironmentObject`).

*   `[ ]` **2. UI for Authentication:**
    *   `[ ]` Build the Login and Registration screens in SwiftUI.
    *   `[ ]` Connect the UI to the `AuthService`.
    *   `[ ]` On successful login, navigate the user to the main dashboard view.

*   `[ ]` **3. Synchronization Service (`SyncService.swift`):**
    *   `[ ]` **Implement `pull()` method:**
        *   `[ ]` Retrieve the `last_pulled_at` timestamp from local app storage (e.g., `UserDefaults`).
        *   `[ ]` Make a `GET` request to the `/api/sync/pull` endpoint.
        *   `[ ]` In a single database batch operation, process the `changes` payload:
            *   Create new records from the `created` arrays.
            *   Update records from the `updated` arrays.
            *   Delete records from the `deleted` arrays (hard delete from local DB).
        *   `[ ]` On success, save the new `timestamp` from the response to local storage.
    *   `[ ]` **Implement `push()` method:**
        *   `[ ]` Use WatermelonDB's APIs to gather all locally created, updated, and deleted records.
        *   `[ ]` Format these changes into the JSON structure expected by the `/api/sync/push` endpoint.
        *   `[ ]` Make a `POST` request with the changes.
        *   `[ ]` On success, clear the local change queue.
    *   `[ ]` **Implement Sync Triggers:**
        *   `[ ]` Trigger a full `push` then `pull` sequence on app launch when online.
        *   `[ ]` Set up a network reachability listener to trigger a sync when the app comes back online.

*   `[ ]` **4. First Feature: Client List View:**
    *   `[ ]` Create a `ClientsView.swift`.
    *   `[ ]` Use WatermelonDB's `@Query` property wrapper to observe the `clients` table.
    *   `[ ]` Display the list of clients reactively. The list should update automatically after a sync.
    *   **Goal:** Prove the core offline-first loop works. The user can log in, sync data, go offline, and still see their client list.

---

## Phase 2: Feature Implementation (Offline-First)

**Goal:** Build out the core features of the app. Every action must modify the local WatermelonDB first and be queued for the next sync.

*   `[ ]` **1. Client Management:**
    *   `[ ]` **Create/Edit Client:** Build a form that creates or updates a `Client` record in WatermelonDB.
    *   `[ ]` **Delete Client:** Implement a button that performs a local soft-delete (or hard-delete, which will be synced as a "deleted" ID).
    *   `[ ]` **Client Detail View:**
        *   `[ ]` Create a tabbed view for a single client.
        *   `[ ]` **Measurements Tab:** View, create, update, and delete `ClientMeasurement` records locally.
        *   `[ ]` **Photos Tab:** View, upload, and delete `ClientProgressPhoto` records. (Note: Photo upload itself will be a direct API call, but the record metadata is created locally).
        *   `[ ]` **Workouts Tab:** View a history of `WorkoutSession` records for the client.
        *   `[ ]` **Packages Tab:** View purchased `ClientPackage` records.
        *   `[ ]` **Assessments Tab:** View and log `AssessmentResult` records.

*   `[ ]` **2. Live Workout Session:**
    *   `[ ]` **Start Session:** Create a new `WorkoutSession` record in WatermelonDB with `status = 'IN_PROGRESS'`.
    *   `[ ]` **Live Workout UI:** Build the interface for an active session.
    *   `[ ]` **Add/Log Exercises:** Create `ClientExerciseLog` records locally for each set performed.
    *   `[ ]` **Rest Timers:** Implement client-side rest timers.
    *   `[ ]` **Finish Session:** Update the `WorkoutSession` record's `status` to `'COMPLETED'` and set the `endTime`.

*   `[ ]` **3. Programs & Templates:**
    *   `[ ]` Build a read-only browser for `WorkoutProgram` and `WorkoutTemplate` records synced from the server.
    *   `[ ]` Implement "Start Guided Workout" which uses a `WorkoutTemplate` to pre-populate a new `WorkoutSession`.

*   `[ ]` **4. Calendar & Bookings:**
    *   `[ ]` Implement a native calendar view (e.g., using `UICalendarView`).
    *   `[ ]` Display `Booking` and planned `WorkoutSession` records from the local database.
    *   `[ ]` Implement functionality to create new planned sessions locally.

---

## Phase 3: Polish, Native Integrations & UX

**Goal:** Elevate the app from functional to delightful by adding native features and refining the user experience.

*   `[ ]` **1. Push Notifications:**
    *   `[ ]` Configure the app for Apple Push Notification service (APNs).
    *   `[ ]` On login, request user permission for notifications.
    *   `[ ]` On permission grant, retrieve the device push token.
    *   `[ ]` Create a `POST /api/profile/me/push-token` call in the `AuthService` to register the token with the backend.

*   `[ ]` **2. UI/UX Refinements:**
    *   `[ ]` Add SwiftUI animations and smooth transitions between screens.
    *   `[ ]` Implement haptic feedback for key interactions (e.g., completing a set, starting a timer).
    *   `[ ]` Implement full Dark Mode support.
    *   `[ ]` Build polished loading skeletons and empty states for all views.

*   `[ ]` **3. Advanced Sync Logic:**
    *   `[ ]` Implement a background sync task to allow data to sync even when the app isn't in the foreground.
    *   `[ ]` Build robust error handling for failed syncs (e.g., a "Sync Failed" banner with a retry button).

*   `[ ]` **4. Accessibility:**
    *   `[ ]` Ensure all UI elements are accessible with VoiceOver.
    *   `[ ]` Support Dynamic Type for adjustable font sizes.

---

## Phase 4: Testing & Deployment Preparation

**Goal:** Ensure the app is stable, bug-free, and ready for submission to the App Store.

*   `[ ]` **1. Testing:**
    *   `[ ]` **Unit Tests (XCTest):** Write tests for services (`AuthService`, `SyncService`) and view model logic.
    *   `[ ]` **UI Tests (XCUITest):** Create UI tests for critical user flows (Login, Start Workout, Add Client).
    *   `[ ]` **Manual QA:** Conduct thorough testing in various network conditions (Online, Offline, "Flaky" 3G).

*   `[ ]` **2. CI/CD (Continuous Integration/Continuous Deployment):**
    *   `[ ]` Set up a CI pipeline (e.g., GitHub Actions, Xcode Cloud) to automatically build and run tests on every pull request.
    *   `[ ]` Configure automatic builds and deployments to TestFlight.

*   `[ ]` **3. App Store Connect Setup:**
    *   `[ ]` Create the app record in App Store Connect.
    *   `[ ]` Prepare screenshots, app previews, descriptions, and privacy information.
    *   `[ ]` Configure In-App Purchases if premium tiers are to be supported natively.

*   `[ ]` **4. Beta Testing:**
    *   `[ ]` Deploy builds to TestFlight for internal QA and a small group of beta testers.
    *   `[ ]` Gather and address feedback.

---

## Phase 5: Launch & Post-Launch

**Goal:** Successfully launch the app and establish a process for ongoing maintenance and improvement.

*   `[ ]` **1. App Store Submission:**
    *   `[ ]` Submit the final build for App Store review.
    *   `[ ]` Respond to any feedback from the Apple review team.

*   `[ ]` **2. Launch:**
    *   `[ ]` Release the app to the public!
    *   `[ ]` Monitor for any immediate issues.

*   `[ ]` **3. Post-Launch Maintenance:**
    *   `[ ]` **Monitoring:** Integrate Sentry for crash reporting and PostHog for analytics to monitor app health and user behavior.
    *   `[ ]` **Updates:** Plan a regular release cycle for bug fixes, performance improvements, and new features based on user feedback.