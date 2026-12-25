# Kavach

Offline-first, open-source vault for **passwords, API keys, TOTP codes and
recovery codes**, with expiry reminders and peer-to-peer sync between your own
devices. No account, no server, no telemetry.

> **Status: beta.** Every feature below is built and tested, but Kavach has
> not had an independent security review. Keep a separate backup of anything
> critical. See [SECURITY.md](SECURITY.md) and [TODO.md](TODO.md).

Targets: macOS · Linux (incl. Omarchy) · Windows · Android (phone & tablet).

## Screenshots

All data shown is made up.

**Vault on desktop**

<img src="docs/screenshots/vault-desktop.png" width="800" alt="Vault on desktop">

<p>
  <img src="docs/screenshots/vault-phone.png" width="260" alt="Vault on a phone">
  <img src="docs/screenshots/authenticator.png" width="260" alt="Authenticator codes">
  <img src="docs/screenshots/health.png" width="260" alt="Password health">
</p>

<sub>Vault on a phone · Authenticator codes · Password health</sub>

## Features
- **Vault**: logins, API keys, encryption keys, notes; tags, favourites, search;
  Argon2id + XChaCha20-Poly1305, crash-safe file with automatic `.bak`
- **Expiry and rotation**: badges, Health screen (expired, expiring, weak, reused,
  old), one-tap rotate, local reminder notifications
- **Authenticator**: TOTP/HOTP/Steam with live codes and next-code preview; add by
  secret, link, QR (Android), Google Authenticator or Aegis export
- **Recovery codes**: hidden by default, mark used, low warning, save as file
- **Generator**: random passwords and EFF-wordlist passphrases with entropy
- **Android autofill**: fills logins in apps and Chrome after you unlock, and
  asks before saving new or changed passwords ([docs/autofill.md](docs/autofill.md))
- **LAN sync** between your devices: end-to-end encrypted, paired by comparing a
  6-digit code, no server
- **Backups**: encrypted copies to any folder (e.g. a Google Drive/iCloud
  folder), automatic schedule, version list and restore
- **Import/export**: Bitwarden, 1Password, Chrome, CSV; encrypted export
- **Security**: auto-lock (idle and background), clipboard auto-clear, screenshot
  blocking on Android, optional fingerprint or screen-lock unlock, printable recovery kit
- No accounts, no analytics, no telemetry ([PRIVACY.md](PRIVACY.md))

The UI is built on [`sutra_ui`](../sutra_ui) (adaptive phone/tablet/desktop,
no Material). Clone it next to this repository.

## Development (TDD)
```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test                              # unit, bloc, widget, goldens
flutter test --exclude-tags golden        # what CI runs on Linux
flutter test integration_test -d macos    # e2e (or linux / windows / <android id>)
dart run tool/coverage_gate.dart coverage/lcov.info lib/core 90
```
Write the failing test first. Core crypto and OTP code must ship with test
vectors from the relevant RFC.

## Layout
```
lib/core/       pure Dart: crypto, otp, password, platform interfaces
lib/features/   <feature>/{domain,data,bloc,view}
lib/platform/   plugin-backed implementations (biometrics, files, notifications, QR, screen guard)
lib/app/        AppServices, KavachApp, HomeShell
docs/           architecture, Google Drive setup, dependencies
test/           mirrors lib/
integration_test/  end-to-end flows
```

## License
MIT. See [LICENSE](LICENSE).
