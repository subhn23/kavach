# Contributing to Kavach

Thanks for helping. Kavach guards people's secrets, so changes are held to a
high bar: every change ships with tests, and security-relevant changes get an
extra review.

## Setup

```
parent/
  kavach/     this repository
  sutra_ui/   the design system (path dependency)
```

```sh
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter test                         # unit, bloc, widget, goldens
flutter test --exclude-tags golden   # what CI runs on Linux
flutter test integration_test -d macos   # or windows / linux / an Android device
```

## Rules

- **Test first.** Write the failing test, then the code. Bug fixes start with a
  test that reproduces the bug.
- **Coverage.** CI fails below 90% line coverage for `lib/core` and 85% overall
  (`tool/coverage_gate.dart`).
- **Goldens.** If you change how a screen looks on purpose, run
  `flutter test --tags golden --update-goldens` on macOS and commit the images.
- **No new network access** without discussion. Kavach makes no network calls
  except LAN sync (when the user turns it on) and backups to a location the
  user chooses. No analytics, crash reporting or telemetry, ever.
- **Crypto.** Do not implement primitives. Format changes need a new version
  number, a migration, and a new golden vault.
- **UI** uses `sutra_ui` widgets only (no Material). Check light, dark, phone
  and desktop.
- `flutter analyze` must be clean; format with `dart format`.

## Pull requests

Keep them focused. Describe what changed, why, and how you tested it. Fill in
the template's security checklist.

Report vulnerabilities privately, see [SECURITY.md](SECURITY.md).
