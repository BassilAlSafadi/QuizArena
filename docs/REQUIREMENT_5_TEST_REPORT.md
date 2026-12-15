# Requirement 5 – Test Report

## Summary

Requirement 5 test coverage includes unit, widget, and Android integration tests.
The unit and widget suite previously completed with **90 passing tests**. The
team has now reported that **both integration tests passed** on an Android
device. Device model, Android version, and the exact integration-test run date
were not provided.

The integration results below are recorded from the team's report; they were
not rerun while preparing this document.

## Integration test results

| Test | What it verifies | Result |
|---|---|---|
| Solo game saves result history and queues leaderboard score | Plays a five-question game, then checks the result, saved match and answers, queued score, and sync/finish notifications. | Passed (team-reported) |
| Solo game loads cached questions when remote APIs are offline | Seeds saved questions, simulates unavailable remote APIs, plays offline, and verifies the result, retained cache, queued score, and sync request. | Passed (team-reported) |

These flows use in-memory SQLCipher storage and test doubles for remote APIs
and platform services. They exercise local persistence and queuing without
requiring live trivia, Gemini, or Firebase services.

## Running the tests

From the repository root, run the complete device test script in PowerShell:

```powershell
.\scripts\run-tests.ps1
```

To select a connected emulator or phone explicitly:

```powershell
.\scripts\run-tests.ps1 -DeviceId emulator-5554
```

The script resolves Flutter dependencies, runs unit and widget tests, builds
and installs a debug APK, performs an app-launch smoke check, collects Flutter
logs, and runs the integration tests. It writes a timestamped transcript under
`test-results\`.

To run only the integration tests:

```powershell
flutter test integration_test -d emulator-5554 --reporter expanded
```

Replace `emulator-5554` with the connected device ID shown by `adb devices`.
The Android build requires NDK `28.2.13676358`.

## Overall status

| Test layer | Result |
|---|---|
| Unit and widget tests | 90 passed (previously recorded) |
| Integration tests | 2 passed (team-reported) |
| Integration execution during report preparation | Not rerun |
