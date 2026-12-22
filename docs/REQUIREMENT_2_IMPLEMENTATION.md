# Quiz Arena – Restructure & Requirement #2 Implementation Notes

This document explains everything that was changed in the project, in the order it was done,
and **why** each decision was made. It is meant for the whole team (to understand and extend the
code) and as source material for the project report (Requirement #6).

---

## Table of contents

1. [Phase 1 – Splitting `main.dart` into a project structure](#phase-1--splitting-maindart-into-a-project-structure)
2. [Phase 2 – Requirement #2 overview](#phase-2--requirement-2-overview)
3. [Environment configuration (`--dart-define`)](#3-environment-configuration---dart-define)
4. [The single Dio client and its 5 interceptors](#4-the-single-dio-client-and-its-5-interceptors)
5. [Error model (`AppException`)](#5-error-model-appexception)
6. [Question generation with Gemini (LLM)](#6-question-generation-with-gemini-llm)
7. [Open Trivia DB (categories + fallback questions)](#7-open-trivia-db-categories--fallback-questions)
8. [SQLite: API cache + offline queue](#8-sqlite-api-cache--offline-queue)
9. [Firebase Authentication](#9-firebase-authentication)
10. [Cloud Firestore data model](#10-cloud-firestore-data-model)
11. [Offline-first sync (`SyncService`)](#11-offline-first-sync-syncservice)
12. [Dependency wiring (Provider) and MVVM layers](#12-dependency-wiring-provider-and-mvvm-layers)
13. [UI changes](#13-ui-changes)
14. [Android build changes](#14-android-build-changes)
15. [Tests](#15-tests)
16. [How to run](#16-how-to-run)
17. [Requirement #2 checklist (vs. the PDF)](#17-requirement-2-checklist-vs-the-pdf)
18. [What is NOT done yet / next steps](#18-what-is-not-done-yet--next-steps)

---

## Phase 1 – Splitting `main.dart` into a project structure

### Starting point
The repository contained one 3,776-line `main.dart` with every screen, model, store and the
storage code, plus `pubspec.yaml` and the logo at the repository root. There was no `lib/` folder
and no Android project, so the code could not be built as-is and several people could not work on
it in parallel without merge conflicts.

### What was done
* The file was split **mechanically** (a script cut it by line ranges, so the code was not
  rewritten) into 29 files under `lib/`, one class (plus its private `State`) per file.
* Every file uses `package:quiz_arena/...` imports.
* The app's behaviour was kept identical. Only these renames were made:
  | Before | After | Why |
  |---|---|---|
  | `Resultsscreen2` | `ResultsHistoryScreen` | descriptive name |
  | `LeaderboardScreen2` | `LeaderboardRankingScreen` | descriptive name |
  | `_buildLightTheme()` / `_buildDarkTheme()` inside `MyApp` | `AppTheme.light()` / `AppTheme.dark()` in `core/theme/app_theme.dart` | themes are shared, not part of one widget |
  | package name `project` | `quiz_arena` | meaningful package / import name |
  | `Assets/quiz_arena_logo.jpg` | `assets/quiz_arena_logo.jpg` | Android/Linux file systems are case-sensitive; lowercase is the Flutter convention |
* `flutter create --platforms android .` generated the `android/` project (existing files untouched).
* Added `.gitignore`, `analysis_options.yaml` (flutter_lints) and a README with the folder map.

### Resulting layout (MVVM)

```
views  ->  viewmodels  ->  repositories  ->  data sources (Dio APIs / Firebase / SQLite)
```

```
lib/
  main.dart                      start-up: storage, Firebase, dependencies, runApp
  app.dart                       MaterialApp + themes + first screen
  firebase_options.dart          Firebase config (placeholder until `flutterfire configure`)
  core/
    config/app_config.dart       dev/prod environment configuration
    di/app_dependencies.dart     builds every object once, exposes them with Provider
    errors/app_exceptions.dart   app exception types with user-friendly messages
    network/
      dio_client.dart            the single configured Dio client + guardApi()
      request_spacer.dart        serialises requests for the rate limit
      connectivity_service.dart  online/offline detection
      interceptors/              logging, header/token, rate-limit, retry, error-mapping
    theme/                       AppTheme, themeNotifier
    utils/                       validators, ISO week id
  data/
    models/                      QuizQuestion, QuizSet, DifficultyPlan, TriviaCategory, GameResult, LeaderboardEntry
    local/                       AppStorage (SharedPreferences), ResultsStore, LeaderboardStore
      database/                  AppDatabase (sqflite), ApiCacheDao, PendingChangesDao
    remote/                      GeminiApi, QuizPrompt, QuestionParser, TriviaApi,
                                 FirestoreDataSource, FirebaseBootstrap
    repositories/                Auth, Category, Question, Score, Leaderboard, Challenge
    sync/sync_service.dart       uploads the offline queue
  viewmodels/                    QuizLoaderViewModel
  views/                         auth/ home/ game/ leaderboard/ results/ widgets/
test/unit/                       unit tests (see §15)
env/dev.example.json             template for the secret config file
```

---

## Phase 2 – Requirement #2 overview

Requirement #2 asks for:

1. A REST API consumed through **one configured Dio client**, configured from a **dev/prod
   environment** chosen with `--dart-define`, with **at least 4 interceptors** (logging in dev only,
   header, error-mapping, retry with backoff).
2. **API responses cached in SQLite** for offline use.
3. **Firebase Authentication** + **Cloud Firestore** (free Spark plan, no Cloud Functions).
4. **Offline-first**: offline changes are saved in SQLite, put in a **queue of pending changes**
   and uploaded **by the app itself** when the connection returns (Firestore's own cache is not
   enough).
5. A literature review and a REST/HTTP analysis (report work – see §18).

On top of that, the team decided that **quiz questions are generated by an LLM (Google Gemini)**:
4-option MCQs whose **difficulty increases through the quiz**.

### Why both Gemini *and* Open Trivia DB?
The PDF names the Open Trivia Database and describes Quiz-Arena-specific interceptor rules for it
(session token, rate limit, response codes). To follow the team's decision **and** keep every rule
of the specification, the app uses:

| API | Used for |
|---|---|
| **Gemini** (`generativelanguage.googleapis.com`) | generating the quiz questions (primary source) |
| **Open Trivia DB** (`opentdb.com`) | the category list on the Game Setup screen, and **fallback questions** when Gemini is unavailable (no key, quota exceeded, invalid output) |

Both go through the **same** Dio client. It is worth mentioning the Gemini choice to the
instructor and in the report.

---

## 3. Environment configuration (`--dart-define`)

File: `lib/core/config/app_config.dart`

`AppConfig.fromEnvironment()` reads compile-time values:

| Key | Default | Meaning |
|---|---|---|
| `ENV` | `dev` | `dev` or `prod` |
| `GEMINI_API_KEY` | *(empty)* | Gemini key – **never committed** |
| `GEMINI_MODEL` | `gemini-3.8-flash` | model name |
| `GEMINI_BASE_URL` | `https://generativelanguage.googleapis.com/v1beta` | |
| `TRIVIA_BASE_URL` | `https://opentdb.com` | |

Values that depend on the flavour:

| | dev | prod |
|---|---|---|
| connect timeout | 30 s | 15 s |
| receive timeout | 45 s (LLM answers are slow) | 30 s |
| max retries | 3 | 2 |
| logging interceptor | **on** | **off** |

Also: retry base delay 600 ms, Open Trivia minimum spacing 5 s.

Nothing network-related is hard-coded in screens or view-models; data sources build URLs from
`AppConfig`.

**Secret handling:** the key lives in `env/dev.json` (git-ignored, see `.gitignore`), created from
`env/dev.example.json`, and is passed with `--dart-define-from-file=env/dev.json`.

---

## 4. The single Dio client and its 5 interceptors

File: `lib/core/network/dio_client.dart`

`DioClient.create(config)` builds one `Dio` with `BaseOptions` (timeouts, `Accept: application/json`)
and adds the interceptors **in this order**:

| # | Interceptor | File | What it does |
|---|---|---|---|
| 1 | **Header / token** | `header_token_interceptor.dart` | Gemini requests: adds `x-goog-api-key` (rejects early with `ApiAuthException` if no key is configured). Open Trivia question requests (marked with `extra['useTriviaToken']`): requests a **session token** the first time and adds `token=` to every question request so questions don't repeat. On `response_code` **3** (token not found) it requests a **new** token; on **4** (token exhausted) it **resets** the token; then it **repeats the request once automatically**. |
| 2 | **Rate limit** | `rate_limit_interceptor.dart` + `request_spacer.dart` | Open Trivia allows 1 request per IP every 5 s. `RequestSpacer` serialises requests to that host so they are ≥ 5 s apart (token requests share the same spacer). |
| 3 | **Logging** (dev only) | `logging_interceptor.dart` | Prints method, URL, status, error type. Only added when `config.isDev`. The token query parameter is masked and the API key header is never printed. |
| 4 | **Retry with backoff** | `retry_interceptor.dart` | Retries **timeouts**, **408**, **429** and **5xx** with exponential backoff `base × 2^attempt + jitter` (honours `Retry-After`). Also retries Open Trivia's own "rate limit" answer (`response_code 5`). Max attempts from config. Connection errors (no internet) are **not** retried, so offline mode reacts quickly. |
| 5 | **Error mapping** | `error_mapping_interceptor.dart` | Converts every `DioException` into an `AppException` (stored in `DioException.error`). It also turns Open Trivia responses that are HTTP 200 but have `response_code ≠ 0` into a `TriviaApiException` with a readable message, and reads Gemini's `{"error":{"message":…}}` bodies for 400s. |

**Why this order?** Request-side interceptors run top-to-bottom: the token must be present before
the request is spaced/logged; the retry interceptor must see the *raw* Dio error (before mapping),
and every retried request goes through the full chain again (so it is re-spaced and re-logged).

`guardApi()` wraps every API call so callers only ever see `AppException`s.

The token interceptor uses a second, **interceptor-free** Dio (`tokenDio`) only for the token
endpoint, to avoid recursion. It shares the same `BaseOptions` and the same rate-limit spacer.

---

## 5. Error model (`AppException`)

File: `lib/core/errors/app_exceptions.dart`

| Exception | When | Message shown |
|---|---|---|
| `NetworkException` | no connection | "No internet connection." |
| `ApiTimeoutException` | connect/send/receive timeout | "The server took too long to respond…" |
| `RateLimitException` | HTTP 429 | "Too many requests…" |
| `ServerException` | 5xx / unexpected status | "The server had a problem…" |
| `ApiAuthException` | 401/403, or Gemini key missing | "The API key is missing or was rejected." |
| `BadRequestException` | 400 | API's own message if present |
| `TriviaApiException(code)` | Open Trivia `response_code` 1–5 | one message per code (e.g. 4 → "All questions of this category were already used.") |
| `ParseException` | response arrived but is invalid (bad JSON, 3 options, duplicate options, wrong index…) | "Received invalid question data." |
| `AuthFailure` | sign-in related (challenges without an online account) | custom |

---

## 6. Question generation with Gemini (LLM)

### 6.1 Difficulty ramp – `data/models/difficulty_plan.dart`
Difficulty is planned **in the app**, not left to the model, so it is guaranteed and testable.
Scale: 1 very easy · 2 easy · 3 medium · 4 hard · 5 expert.

| Selected difficulty | First question → last question |
|---|---|
| Easy | 1 → 3 |
| Medium | 2 → 4 |
| Hard | 3 → 5 |

`level_i = round(start + (end − start) · i / (n − 1))`, which is **non-decreasing** by construction.
Example: Easy, 5 questions → `[1, 2, 2, 3, 3]`; Hard, 3 questions → `[3, 4, 5]`.

### 6.2 The prompt – `data/remote/quiz_prompt.dart`
The prompt explicitly tells Gemini:
* write exactly *N* questions about the chosen category;
* **every question has EXACTLY 4 answer options**, exactly **one** correct, three plausible wrong ones;
* options must be distinct and short, no "all/none of the above";
* `correctIndex` is the zero-based index (0–3) of the correct option, spread over all positions;
* questions must be factual, unambiguous, English and all different;
* **difficulty INCREASES** – followed by the exact plan, one line per question
  (`Question 3: difficulty 4 (hard)`);
* return **only** a JSON array: `{question, options[4], correctIndex, difficulty}`.

The request (`data/remote/gemini_api.dart`) is a REST `POST
{base}/models/{model}:generateContent` with:
* `generationConfig.responseMimeType = application/json`
* `generationConfig.responseSchema` – a JSON schema for the array (options `minItems 4`, `maxItems 4`)
* `temperature = 0.9` (variety between games).

### 6.3 Parsing and validation – `data/remote/question_parser.dart`, `data/models/quiz_question.dart`
The model is **never trusted blindly**:
* text is extracted from `candidates[0].content.parts`; a blocked prompt (`promptFeedback.blockReason`) becomes a `ParseException`;
* Markdown code fences are stripped, JSON decoded (array or `{questions:[…]}`);
* `QuizQuestion.fromJson` enforces: non-empty question, **exactly 4 non-empty, case-insensitively distinct options**, `correctIndex` in 0–3; difficulty clamped to 1–5;
* fewer questions than requested → `ParseException`;
* questions are **stable-sorted by difficulty**, so the order can never go down.

### 6.4 Repository logic – `data/repositories/question_repository.dart`
`getQuestions(category, difficulty, count)`:

1. **Gemini** – if the output is invalid (`ParseException`) it asks **once more**; other errors stop this step.
2. **Open Trivia DB** fallback (skipped if the error was "no internet").
3. **SQLite cache** – the last set for the same category/difficulty/count, or the newest set of that category (offline play).
4. Otherwise the last error is thrown and shown in a SnackBar.

Every successful set is cached. Options are **shuffled locally** (`withOptionOrder`) because LLMs
tend to favour some answer positions; the correct index follows the shuffle.

The result is a `QuizSet(questions, source)`; the UI tells the player when questions come from
Open Trivia DB or from the offline cache.

---

## 7. Open Trivia DB (categories + fallback questions)

File: `lib/data/remote/trivia_api.dart`

* `GET /api_category.php` → list of `{id, name}` → `TriviaCategory`.
* `GET /api.php?amount=&type=multiple&difficulty=&encode=url3986&category=` with the token flag.
  Questions are requested **encoded** (`url3986`) and **decoded in the model layer**
  (`QuestionParser.fromOpenTrivia`), as the specification requires.
* To keep the rising difficulty, the fallback makes **one request per difficulty bucket**
  (levels 1–2 → easy, 3 → medium, 4–5 → hard), easiest first; the spacer keeps them 5 s apart.

`CategoryRepository` loads categories from the API → caches them in SQLite → falls back to the
cache, and finally to a built-in list of 4 categories. It also maps a category name to its Open
Trivia id for the fallback questions.

---

## 8. SQLite: API cache + offline queue

Files: `lib/data/local/database/*.dart` (package `sqflite`)

```sql
CREATE TABLE api_cache (
  cache_key  TEXT PRIMARY KEY,     -- 'categories', 'questions|<cat>|<diff>|<count>'
  body       TEXT NOT NULL,        -- JSON
  fetched_at INTEGER NOT NULL      -- epoch ms
);

CREATE TABLE pending_changes (     -- the app's own offline queue
  id         TEXT PRIMARY KEY,     -- device-generated UUID (also the Firestore doc id)
  type       TEXT NOT NULL,        -- 'score' | 'profile'
  payload    TEXT NOT NULL,        -- JSON
  created_at INTEGER NOT NULL,
  attempts   INTEGER NOT NULL DEFAULT 0,
  last_error TEXT
);
CREATE INDEX idx_pending_created ON pending_changes(created_at);
```

* `ApiCacheDao.put/get/latestWithPrefix`.
* `PendingChangesDao.enqueue` uses `ConflictAlgorithm.ignore` (same id twice → stored once),
  `all()` returns oldest first and skips changes that failed 10 times (dead letters),
  `markFailed` increments `attempts`.
* `AppDatabase.version = 1`. Requirement #3 adds the remaining tables (players, categories,
  cached_questions, question_packs, pack_questions, matches, match_answers, pending_scores),
  indexes and encryption by bumping the version and adding an `onUpgrade`.

---

## 9. Firebase Authentication

Files: `lib/data/remote/firebase_bootstrap.dart`, `lib/firebase_options.dart`,
`lib/data/repositories/auth_repository.dart`

* `FirebaseBootstrap.init()` initialises Firebase **only if** `firebase_options.dart` is configured.
  It currently contains placeholders (`REPLACE_ME`); running `flutterfire configure` replaces it.
* `AuthRepository`:
  * `register` → `createUserWithEmailAndPassword`, sets the display name, queues the player profile, then signs out (the existing UI sends the user back to Login);
  * `login` → `signInWithEmailAndPassword`, opens the local session (`AppStorage.openSession`) so per-user results keep working, queues a profile upsert;
  * `sendPasswordReset` → Firebase password-recovery email (for the Requirement #1 recovery screen);
  * `logout`;
  * Firebase error codes are turned into friendly messages (wrong password, email in use, no network…).
* **Fallback:** while Firebase isn't configured, the same methods use the old local account store
  (`AppStorage`, SHA-256 password hash), so the app keeps working for everyone during development.
* Login, Sign-up and Logout screens now call `AuthRepository` instead of `AppStorage` directly.

---

## 10. Cloud Firestore data model

File: `lib/data/remote/firestore_data_source.dart`

| Collection | Document | Content |
|---|---|---|
| `players` | `{uid}` | nickname, email, updatedAt |
| `scores` | `{eventId}` | one doc per finished game (uid, name, score, mode, category, difficulty, correct, total, weekId, playedAt) |
| `leaderboard_global` | `{uid}` | name, totalScore, games |
| `leaderboard_weekly/{weekId}/players` | `{uid}` | name, **bestScore** of that ISO week (`2026-W49`) |
| `challenges` | `{id}` | creator, category, difficulty, **the exact question set** |
| `challenges/{id}/attempts` | `{uid}` | name, score (first attempt only) |
| `packs` | `{id}` | owner, title, questions (shared custom packs) |

### Conflict handling already built in (from the PDF's Quiz Arena page)
| Rule | How |
|---|---|
| A score upload retried after a lost connection must not count twice | Each game has a device-generated UUID. `submitScore` runs a **transaction**: if `scores/{eventId}` already exists it does nothing; otherwise it writes the score **and** updates the leaderboards in the same transaction. |
| Keep each player's best weekly score | The weekly doc stores `max(old bestScore, new score)` inside the transaction. |
| Only the first completed challenge attempt counts | `submitChallengeAttempt` transaction: if `attempts/{uid}` exists → returns `false` and writes nothing. |

Only the free Spark plan features are used: no Cloud Functions, all logic runs in the app with
client-side transactions.

---

## 11. Offline-first sync (`SyncService`)

File: `lib/data/sync/sync_service.dart`

```
finish a game ──► ScoreRepository.submit ──► SyncService.queueScore
                                               │
                                               ▼
                                   SQLite pending_changes (UUID)
                                               │
          app start / connectivity back online / right after queuing
                                               ▼
                                     SyncService.syncNow()
                     for each change (oldest first):
                        upload to Firestore ──► success → delete row
                                            └─► failure → attempts+1, stop if offline
                     then refresh the global leaderboard
```

* Uses `connectivity_plus` (`ConnectivityService`) to detect when the connection returns.
* Does not run in parallel with itself (`_running` flag).
* Does nothing while Firebase isn't configured or no one is signed in with Firebase: changes simply wait in SQLite.
* Exposes `pendingCount` (a `ValueNotifier<int>`) so a "changes waiting" badge can be added to the UI.
* Repositories depend on the small `SyncTrigger` interface, not on `SyncService` itself (easier to mock in tests).

---

## 12. Dependency wiring (Provider) and MVVM layers

* `lib/core/di/app_dependencies.dart` creates, once: `AppConfig` → `Dio` → `AppDatabase`/DAOs →
  data sources → repositories → `SyncService`.
* `main.dart`:
  ```dart
  await AppStorage.init();
  await FirebaseBootstrap.init();
  final deps = await AppDependencies.create();
  deps.sync.start();
  runApp(MultiProvider(providers: deps.providers, child: const MyApp()));
  ```
* Screens get repositories with `context.read<…>()` – **Provider** is also the state-management
  library Requirement #3 asks for.
* First view-model: `QuizLoaderViewModel` (loading flag, error message, `load()`), used by the
  Start Game button.

---

## 13. UI changes

| Screen | Change |
|---|---|
| Login / Sign-up | call `AuthRepository` (Firebase or local fallback) |
| Home | logout via `AuthRepository` |
| Game Setup | categories from `CategoryRepository` (Open Trivia API → cache → built-in) instead of the old placeholder `CategoryApi` URL |
| Game Mode | the 3 hard-coded demo questions were removed; the new `_StartGameButton` shows "GENERATING QUESTIONS…" with a spinner, loads the quiz through `QuizLoaderViewModel`, shows a SnackBar on error / fallback / offline, then opens the Question screen |
| Question | when the quiz ends, the result is also queued for the online leaderboards (`ScoreRepository.submit`) |

---

## 14. Android build changes

| Change | File | Reason |
|---|---|---|
| `INTERNET` + `ACCESS_NETWORK_STATE` permissions | `android/app/src/main/AndroidManifest.xml` | release builds need internet; connectivity detection |
| `minSdk = 24` | `android/app/build.gradle.kts` | required by `firebase_auth` |
| `compileSdk = 36` | same | required by newer AndroidX libraries |
| Android Gradle Plugin 8.7.3 → **8.9.1** | `android/settings.gradle.kts` | `androidx.core 1.18` requires AGP ≥ 8.9.1 |
| Kotlin plugin 2.1.0 → **2.3.0** | same | Firebase Auth's Android library was compiled with Kotlin 2.4 metadata |
| `kotlinOptions { jvmTarget }` → `kotlin { compilerOptions { jvmTarget } }` | `build.gradle.kts` | old DSL is an error in Kotlin 2.3 |
| `kotlin.incremental=false` | `android/gradle.properties` | the project is on drive **F:** and the pub cache on **C:**; Kotlin's incremental caches crash across drives ("Could not close incremental caches") |
| NDK left at Flutter's default | — | the local NDK 27 folder is an empty/failed install; plugins only *warn* about NDK 27 |

Result: `flutter build apk --debug` → **✓ Built build/app/outputs/flutter-apk/app-debug.apk**.

---

## 15. Tests

`flutter test` → **19 tests, all passing**. `flutter analyze` → **no issues**.

The network tests use `test/unit/fake_adapter.dart`, a fake `HttpClientAdapter`, so **no internet
is needed** (the API is mocked, as Requirement #5 demands).

| File | What is tested |
|---|---|
| `test/unit/network_test.dart` | API-key header added; missing key fails without a network call; prompt contains the 4-option rule; session token requested and added; **token recovery** for response codes 3 (new token) and 4 (reset); other codes → `TriviaApiException`; url3986 decoding; retry of 500 then success; timeouts retried then mapped to `ApiTimeoutException`; 429 → `RateLimitException`; 403 → `ApiAuthException` without retry; connection error → `NetworkException` |
| `test/unit/question_logic_test.dart` | difficulty plan never decreases for every setting/length; prompt wording; parser strips code fences and sorts by difficulty; rejects 3 options, duplicate options, invalid index, bad JSON, too few questions; blocked prompt; option shuffling keeps the correct answer; ISO week id |

---

## 16. How to run

1. Get a free Gemini key at <https://aistudio.google.com/apikey>.
2. Copy the template and put the key in it (this file is git-ignored):
   ```powershell
   Copy-Item env\dev.example.json env\dev.json
   ```
3. Run:
   ```powershell
   flutter run --dart-define-from-file=env/dev.json
   ```
   Production flavour (no logging, shorter timeouts):
   ```powershell
   flutter build apk --dart-define=ENV=prod --dart-define=GEMINI_API_KEY=<key>
   ```
4. **Firebase (one teammate does this once):**
   1. Create a project at <https://console.firebase.google.com> (Spark plan).
   2. Enable **Authentication → Email/Password** and **Firestore Database**.
   3. Run:
      ```powershell
      dart pub global activate flutterfire_cli
      ```
      ```powershell
      flutterfire configure --platforms=android --android-package-name=com.quizarena.quiz_arena
      ```
      This overwrites `lib/firebase_options.dart`; commit it (it is client config, not a secret).
   4. Suggested Firestore rules (development):
      ```
      rules_version = '2';
      service cloud.firestore {
        match /databases/{db}/documents {
          match /players/{uid} { allow read: if request.auth != null; allow write: if request.auth.uid == uid; }
          match /scores/{id} { allow read: if request.auth != null; allow create: if request.auth.uid == request.resource.data.uid; }
          match /leaderboard_global/{uid} { allow read: if true; allow write: if request.auth.uid == uid; }
          match /leaderboard_weekly/{week}/players/{uid} { allow read: if true; allow write: if request.auth.uid == uid; }
          match /challenges/{id} {
            allow read, create: if request.auth != null;
            match /attempts/{uid} { allow read: if request.auth != null; allow create: if request.auth.uid == uid; }
          }
          match /packs/{id} { allow read, create: if request.auth != null; }
        }
      }
      ```

Without a key and without Firebase the app still runs: questions come from Open Trivia DB and
accounts are local.

---

## 17. Requirement #2 checklist (vs. the PDF)

| PDF requirement | Status | Where |
|---|---|---|
| REST API with **one configured Dio client** | ✅ | `core/network/dio_client.dart` |
| Base URLs, timeouts, default headers from **dev/prod env config** via `--dart-define`; nothing hard-coded in screens/VMs | ✅ | `core/config/app_config.dart`, `env/` |
| Logging interceptor, **dev builds only** | ✅ | `logging_interceptor.dart` |
| Header interceptor (token interceptor for Quiz Arena) | ✅ | `header_token_interceptor.dart` |
| Token: request, add to every question request, renew automatically when missing/used up | ✅ (tested) | same |
| Error-mapping interceptor → app exception types with friendly messages, incl. API's own codes | ✅ (tested) | `error_mapping_interceptor.dart`, `app_exceptions.dart` |
| Retry interceptor with backoff for timeouts and server errors; respects the rate limit | ✅ (tested) | `retry_interceptor.dart`, `rate_limit_interceptor.dart` |
| Questions requested **encoded** and **decoded in the model layer** | ✅ (Open Trivia, `url3986`) | `trivia_api.dart`, `question_parser.dart` |
| API responses **cached in SQLite** | ✅ | `api_cache` table |
| **Firebase Authentication** | ✅ code, ⏳ needs `flutterfire configure` | `auth_repository.dart` |
| **Cloud Firestore** for player profiles, global & weekly leaderboards, friend challenges (exact question set), shared packs | ✅ data layer, ⏳ needs Firebase project; challenge/pack **screens** not built | `firestore_data_source.dart`, `challenge_repository.dart` |
| No Cloud Functions / Blaze plan | ✅ | client transactions only |
| Offline changes → SQLite → **own pending queue** → uploaded by the app when online | ✅ | `pending_changes`, `sync_service.dart` |
| LLM (Gemini) generates 4-option MCQs with increasing difficulty *(team decision)* | ✅ (tested) | `gemini_api.dart`, `quiz_prompt.dart`, `difficulty_plan.dart` |
| Literature review + REST/HTTP protocol analysis | ❌ report work | — |

---

## 18. What is NOT done yet / next steps

1. **Firebase project** – create it and run `flutterfire configure` (see §16). Until then, auth uses the local fallback and the queue just waits.
2. **Gemini API key** – each developer puts their own key in `env/dev.json`.
3. **End-to-end run on the emulator** with a real key + Firebase, then test offline mode (airplane mode → finish a game → back online → the score appears in Firestore).
4. **Screens** for friend challenges, shared packs, the weekly leaderboard tab and password recovery – their repository methods already exist (`ChallengeRepository`, `LeaderboardRepository.weekly()`, `AuthRepository.sendPasswordReset`).
5. **Requirement #3** – remaining SQLite tables, indexes, database encryption, "don't repeat cached questions until all of a category were used", and moving more screen logic into Provider view-models (the static `ResultsStore` / `LeaderboardStore` should become repositories + view-models).
6. **Report (Requirement #2 part)** – literature review on client–server communication in mobile games (REST, token sessions, rate limiting, leaderboard design) with real citations, and an analysis of the HTTP requests above (methods, status codes, headers, JSON bodies, the Open Trivia `response_code` convention vs. HTTP status codes, Gemini's error bodies). The tables in §4, §5 and §10 are a good starting point.
7. Housekeeping: `.gitkeep` files in folders that now contain code can be deleted.
