# Architecture

## Layers

```
lib/
  core/        pure Dart: crypto, OTP, password generator, platform interfaces
  features/    one folder per feature: domain, data, bloc/cubit, view
  platform/    plugin-backed implementations of core/platform interfaces
  app/         composition: AppServices, KavachApp, HomeShell
```

- **State**: BLoC/Cubit. `SessionBloc` (locked/unlocked) lives for the whole
  app; `VaultBloc`, `SyncCubit`, the idle timer and the screen guard live in
  `UnlockedScope` and are thrown away on lock.
- **Dependencies** are passed through `AppServices`, so every platform service
  (clipboard, files, biometrics, notifications, QR, screen guard, sync) has a
  fake in tests.
- **UI** uses `sutra_ui` only (no Material widgets).

## Navigation decision

Kept the **index shell** (`HomeShell` + `SuAdaptiveScaffold`) instead of
adopting `go_router`:

- The locked/unlocked split is the only real "route guard", and it is
  structural: `SessionGate` does not build any vault UI while locked, so there
  is nothing to bypass with a deep link.
- Kavach has no web build and no external deep links, so URLs add nothing.
- Five top-level tabs plus Settings and a two-pane vault on desktop are simple
  local state; dialogs cover everything modal.

Revisit if Kavach gains a web build, OS-level deep links (e.g. an autofill
service opening a specific entry), or nested back-stack needs on phones.

## Android engine sharing

`MainActivity` and the autofill `AutofillActivity` attach to one cached
Flutter engine (`EngineHolder`), so the vault, its unlock state and the
encryption code exist once, in Dart. See docs/autofill.md.

## Sync

See SECURITY.md for the protocol. Files: `features/sync/` (`merge.dart`
last-writer-wins merge with tombstones, `handshake.dart` key exchange and
`SecureSession`, `discovery.dart` UDP broadcast, `sync_service.dart` TCP
listener and orchestration, `trust_store.dart` identity and trusted devices
kept inside the encrypted vault).

## Backups

`features/backup/`: `BackupService` copies the encrypted vault file to a
`BackupTarget` (folder today, Google Drive client ready, see
docs/google-drive.md), keeps the newest 10, runs on unlock when due, and
restores a chosen version after checking its password.
