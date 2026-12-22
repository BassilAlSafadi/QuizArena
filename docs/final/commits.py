"""What each commit did, written from `git show --stat` of that commit."""

EXPLANATIONS = {
    '680518b': 'Creates the repository with its README.',
    '1850b45': 'First version of the app as a single main.dart: sign-in and sign-up forms, login '
               'dialog, theme toggle, home and game mode screens. Adds pubspec.yaml and the logo.',
    '0062c16': 'Extends the single file with the bottom navigation, game tab, leaderboard, results, '
               'game setup, the question screen and a first category API.',
    'd848444': 'An upload that changed no file.',
    '77b6fe3': 'Updates main.dart and pubspec.yaml with the next round of screen work.',
    'eb394ae': 'Splits the app into an MVVM folder structure (core, data, views, view-models) and '
               'adds the backend: Dio client and interceptors, question sources, configuration, '
               'dependency wiring, themes, validators and the Android project.',
    '9e43a15': 'Brings Omar\'s local project into the repository while resolving conflicts: '
               'pubspec files and editor settings.',
    'ce56b05': 'Merges the restructured main branch and switches the database to '
               'sqflite_sqlcipher with flutter_secure_storage.',
    '81c9555': 'Fixes dependency conflicts and the asset entry.',
    '42dcbb6': 'Fixes broken imports, removes placeholder files and adds the Requirement 2 '
               'implementation notes.',
    '45edcdc': 'Fixes compile errors in three database classes.',
    'c36dc72': 'Encrypted SQLite database: version 2 schema and the key provider that keeps the '
               'database password in the Android Keystore.',
    '83db7a7': 'Data access objects for players, categories, cached questions, question packs, '
               'matches and pending scores, plus the match record model.',
    'fee976c': 'Unit tests for the database, the conflict rules and offline question rotation.',
    'c3adef5': 'MatchRepository, synchronisation of pending scores and the match history '
               'view-model, connected to the question screen.',
    '4761ac2': 'Replaces the placeholder values in firebase_options.dart with the project\'s '
               'Firebase settings.',
    'c743aba': 'Adjusts dependency versions for Dart 3.8 and restores ScoreRepository so the '
               'project builds.',
    '31b51b5': 'Connects the Android app to the Firebase project (google-services.json, Gradle '
               'plugin) and adds the Firestore security rules.',
    '95833ff': 'Google sign-in and sign-up: repository method, button widget and both screens.',
    '9a8cf74': 'Adds the OAuth clients that Google sign-in needs to google-services.json.',
    'a962d63': 'Deletes ScoreRepository, which MatchRepository replaced.',
    'ad89a13': 'Adds the text-to-speech, speech recognition and notification packages.',
    'eb52316': 'Input validators and the parser that turns speech into an answer, with tests.',
    '79ee3fe': 'Uploads a later single-file version of the app (local results, leaderboard and '
               'account storage) as main.dart at the repository root.',
    'e9d7a6d': 'NotificationService and VoiceService.',
    '98ba094': 'Starts the services from main.dart and updates the Android build files.',
    '36402e2': 'The question screen reads each question aloud and accepts a spoken answer.',
    'bca2b0c': 'Uses the validators for question count, pass-and-play names and nickname.',
    '364e0ca': 'Android permissions for the microphone and notifications, core library '
               'desugaring and compileSdk 37.',
    '3170253': 'Unit tests for the data models.',
    '5c0bda4': 'Unit tests for the repositories.',
    '74993c2': 'Unit tests for the view-models.',
    '5caacc7': 'Widget tests for login, game setup and shared widgets.',
    '64b2c71': 'Integration tests of the solo game and of offline play.',
    'b6ceebb': 'PowerShell script that runs the tests, installs the APK over adb and saves a log.',
    '10340c5': 'Merges pull request #1 (the Requirement 5 tests) into main.',
    '158e430': 'Resolves the merge and adds the Milestone 1 report with its screenshots.',
    '2cd0ac6': 'Fixes the Android settings for Google sign-in and adds the first-visit '
               'introduction dialog.',
    '90ca9b9': 'Adds the Requirement 5 test report.',
    'a920c42': 'Merges pull request #2 (the test report) into main.',
    'ad76b61': 'Completes the missing screens and features for all requirements, with their '
               'tests, the final report and the demo video.',
    '6ef56e8': 'Merges the two test-report commits from GitHub into the completed project.',
    '5e0d43d': 'Adds the demo video and repository links to the report and updates its commit '
               'history.',
}
