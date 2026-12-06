# Quiz Arena

Trivia Challenge Platform (Flutter) - CSE 431 / CSE 442 Mobile Programming, Fall 2026.

## Getting started

```bash
flutter pub get
cp env/dev.example.json env/dev.json      # put your Gemini API key inside (git-ignored)
flutter run --dart-define-from-file=env/dev.json
flutter analyze
flutter test
```

Firebase: run `flutterfire configure` once (see `docs/REQUIREMENT_2_IMPLEMENTATION.md` §16).
Full explanation of the architecture and Requirement #2: [docs/REQUIREMENT_2_IMPLEMENTATION.md](docs/REQUIREMENT_2_IMPLEMENTATION.md).

## Architecture (MVVM)

```
views  ->  viewmodels  ->  repositories  ->  data sources (API / Firebase / SQLite)
```

```
lib/
  main.dart                  entry point (init storage, runApp)
  app.dart                   MaterialApp, theme wiring, start screen
  core/
    theme/                   AppTheme (light/dark M3) + themeNotifier
    utils/                   validators and helpers
    config/                  dev/prod env config (--dart-define)
    di/                      wiring of all layers (Provider)
    network/                 Dio client + logging/token/rate-limit/retry/error interceptors
    errors/                  app exception types
  data/
    models/                  plain data classes (QuizQuestion, GameResult, LeaderboardEntry)
    local/                   current local storage (SharedPreferences) + stores
      database/              SQLite: api_cache + pending_changes (Req 3 adds the rest + encryption)
    remote/                  Gemini, Open Trivia DB, Firestore data sources
    repositories/            single source of truth used by view-models
  viewmodels/                Provider ChangeNotifiers (QuizLoaderViewModel so far)
  views/
    auth/                    login, signup, login success dialog
    home/                    bottom navigation shell, home screen
    game/                    game tab, setup, mode intro, question screen
    leaderboard/             leaderboard + ranking podium
    results/                 results + history
    widgets/                 shared widgets (theme toggle, auth card/background, ...)
test/unit, test/widget       [TODO] unit + widget tests
integration_test/            [TODO] end-to-end tests
scripts/                     [TODO] adb auto-test script (PowerShell/bash) + README
assets/                      images
```

Folders marked `[TODO]` are empty placeholders (`.gitkeep`) for the remaining requirements.

## Team conventions

- One feature per folder; screens stay in `views/<feature>/`, logic goes in `viewmodels/`, never in widgets.
- Colours and text styles come from the theme (`Theme.of(context)`), not hard-coded in widgets.
- Import with `package:quiz_arena/...` (no relative imports).
- Work on a feature branch, open a PR into `main`, commit often. Tags required: `MS1`, `MS2`, `Final`.
- Do not commit `google-services.json` / `firebase_options.dart` (see `.gitignore`); share them privately.
