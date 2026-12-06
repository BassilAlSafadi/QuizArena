# Quiz Arena

Trivia Challenge Platform (Flutter) - CSE 431 / CSE 442 Mobile Programming, Fall 2026.

## Getting started

```bash
flutter pub get
flutter run
flutter analyze
```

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
    config/                  [TODO] dev/prod env config (--dart-define)
    network/interceptors/    [TODO] Dio client + logging/token/retry/error interceptors
    errors/                  [TODO] app exception types
  data/
    models/                  plain data classes (QuizQuestion, GameResult, LeaderboardEntry)
    local/                   current local storage (SharedPreferences) + stores
      database/              [TODO] SQLite (encrypted) tables, DAOs, pending queue
    remote/                  API / Firebase data sources (CategoryApi for now)
    repositories/            [TODO] single source of truth used by view-models
  viewmodels/                [TODO] Provider ChangeNotifiers, one per feature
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
