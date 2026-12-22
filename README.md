# Quiz Arena

Trivia Challenge Platform (Flutter) - CSE 431 / CSE 442 Mobile Programming, Fall 2026.

## Getting started

```bash
flutter pub get
cp env/dev.example.json env/dev.json      # put your Gemini API key inside (git-ignored)
flutter run --dart-define-from-file=env/dev.json
flutter analyze
flutter test
# On a connected Android emulator/device:
flutter test integration_test -d emulator-5554
```

A recent stable Flutter SDK is required (developed with 3.50).

## Features

- Solo, Pass & Play, Challenge a Friend, Daily Challenge and Custom Pack modes.
- Time and streak bonuses, 50/50 and Skip lifelines, and an answer review after every game.
- Global and weekly leaderboards, day streak, accuracy charts and match history (SQLite).
- Question packs that can be created, edited, shared and imported.
- Email, Google and guest sign-in, password recovery, unique nicknames.
- Questions read aloud, spoken answers and spoken navigation commands.
- Daily, streak and challenge notifications that open the matching screen.
- Light, dark and system themes; one-column phone and two-column tablet/landscape layouts.

Challenge notifications are checked by the app (on start, on return to the foreground and
every minute while open) because the free Firebase plan cannot send server push messages.

## Automated test script (adb)

`scripts/run-tests.ps1` runs on Windows PowerShell with one Android device or emulator
connected:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run-tests.ps1
```

It resolves dependencies, runs the unit and widget tests, builds the debug APK (with
`env/dev.json` when present), installs and launches it over adb, checks that it stays
running, collects its log and runs the integration tests. It ends with `PASS` or `FAIL`
and writes the whole run to `test-results/auto-test-<time>.log`.

Options: `-DeviceId <serial>` picks a device, `-Flutter <path to flutter.bat>` picks an SDK
when the one on `PATH` is too old.

Firebase: run `flutterfire configure` once (see `docs/REQUIREMENT_2_IMPLEMENTATION.md` §16).
Full explanation of the architecture and Requirement #2: [docs/REQUIREMENT_2_IMPLEMENTATION.md](docs/REQUIREMENT_2_IMPLEMENTATION.md).

## Architecture (MVVM)

```
views  ->  viewmodels  ->  repositories  ->  data sources (API / Firebase / SQLite)
```

```
lib/
  main.dart                  entry point (splash screen while services start)
  app.dart                   MaterialApp, theme wiring, start screen
  core/
    theme/                   AppTheme, AppColors, spacing, saved theme choice
    game/                    scoring, lifelines, day streak, challenge comparison
    services/                notifications, voice, challenge watcher
    utils/                   validators, voice command parser
    config/                  dev/prod env config (--dart-define)
    di/                      wiring of all layers (Provider)
    network/                 Dio client + logging/token/rate-limit/retry/error interceptors
    errors/                  app exception types
  data/
    models/                  plain data classes (QuizQuestion, MatchRecord, Challenge, ...)
    local/                   app preferences and session
      database/              SQLCipher SQLite schema, DAOs and offline queues
    remote/                  Gemini, Open Trivia DB, Firestore data sources
    repositories/            single source of truth used by view-models
    sync/                    uploads queued results when the device is online
  viewmodels/                ChangeNotifiers holding screen state and game logic
  views/
    splash/  auth/  home/  game/  challenges/  packs/
    leaderboard/  results/  profile/
    widgets/                 shared widgets
test/
  unit/                      game logic, repositories, view-models, network, database
  widget/                    login, setup, layouts, splash and shared widgets
integration_test/            solo game persistence and offline cached-question flows
scripts/                     adb auto-test script
assets/                      images
```

## Team conventions

- One feature per folder; screens stay in `views/<feature>/`, logic goes in `viewmodels/`, never in widgets.
- Colours and text styles come from the theme (`Theme.of(context)`), not hard-coded in widgets.
- Import with `package:quiz_arena/...` (no relative imports).
- Work on a feature branch, open a PR into `main`, commit often. Tags required: `MS1`, `MS2`, `Final`.
- Do not commit `google-services.json` / `firebase_options.dart` (see `.gitignore`); share them privately.
