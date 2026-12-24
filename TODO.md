# Kavach TODO

Legend: `[x]` done and tested · `[~]` built and unit/widget-tested, not yet checked on real hardware · `[ ]` pending · `[!]` blocked on something outside the code (accounts, certificates, hardware).

Test counts at last run: Kavach 522 (unit, bloc, widget, golden), macOS e2e 1 flow; sutra_ui 128; gallery 65. Coverage: `lib/core` 93.9%, all of `lib/` 93.8%.

## Pending, in suggested order
1. Own release signing key for Android (release builds still use the debug key)
2. CI: `sutra_ui` is private, so the public build cannot check it out
3. Confirm on real devices: device unlock, autofill fill and save, screenshot blocking, reminders
4. Browser extension for desktop autofill, then auto-type for Windows/Linux
5. Sync: keep a conflict copy, automatic background sync
6. Google Drive sign-in (needs OAuth client ids), folder backups on Android
7. Autofill inside the keyboard (Android 11+), macOS system AutoFill (needs an Apple developer account)
8. KeePass and encrypted Aegis import, file attachments, QR from a screenshot, reorder codes
9. Reminders on Windows/Linux, onboarding tour, accessibility pass
10. Release: build on Windows and Linux, installers, splash screen, Linux icon, code signing, independent security review

## 1. Security core
- [x] Argon2id (19 MiB, t=2, p=1) + XChaCha20-Poly1305, versioned `KVCH` format, authenticated header, golden vault file
- [x] Crash-safe file store (tmp, flush, rename, `.bak`)
- [x] Master password create / unlock / lock, policy (12+ chars, strength meter)
- [x] Argon2 in a background isolate
- [x] Measured on the Nokia 6.1 release build: ~1.0 s per unlock (2.2 s the first time). No native Argon2 needed.
- [x] Automatic KDF upgrade when a vault was made with weaker parameters
- [x] Offer the `.bak` copy when the main file is damaged
- [x] Parser fuzz tests
- [x] NFKC-normalised master passwords (with fallback for older vaults)
- [x] Schema migration path (`SchemaMigrator`)
- [x] Auto-lock after inactivity and when the app goes to the background (both configurable)
- [x] Clipboard auto-clear (only if the clipboard still holds our value)
- [x] Change master password (UI + re-encryption; turns biometric unlock off)
- [x] Recovery kit (printable text sheet, never contains the password)
- [~] Device unlock: fingerprint/face with screen-lock (PIN) fallback, asks without a tap, can be turned on from the unlock screen. Fake-tested; needs a check on the phones
- [~] Android `FLAG_SECURE` while unlocked (MethodChannel in MainActivity). Fake-tested; check that screenshots are blocked on the phone.
- [ ] Zero secrets in memory: keys are destroyed on lock, but Dart strings cannot be wiped (documented in SECURITY.md)

## 2. Storage and models
- [x] Entry CRUD, VaultBloc, tags, favourites, search and filters (never searches secret fields)
- [x] Entry types: login, API key, note, encryption key, TOTP-only
- [x] Tombstones for deletes (sync)
- [x] Import: Bitwarden CSV/JSON, 1Password CSV, Chrome CSV, generic CSV, Kavach CSV and encrypted export
- [x] Export: CSV/JSON (warning first, formula-injection guard) and encrypted
- [ ] Import KeePass `.kdbx` (needs a KDBX 4 parser; not started)
- [ ] File attachments
- [ ] Categories/folders beyond tags (tags cover it for now)

## 3. Vault UI
- [x] List / detail / editor, two-pane on desktop
- [x] Expiry badges and "needs rotation" filter
- [x] Rotate (generate, copy, save, reset expiry) from detail and Health
- [x] Health screen: expired / expiring / weak / reused / old
- [x] Empty and error states
- [x] Manual theme and accent (Settings, saved)
- [x] Keyboard never hides the focused field on phones (found on the Nokia, fixed in `sutra_ui`)
- [x] Golden tests: vault (phone + desktop), authenticator, health, unlock, light + dark
- [x] Accessibility checks in tests: tap target labels and size, contrast, 200% text (`test/accessibility/`)
- [ ] Accessibility, still to do: listen through with TalkBack and VoiceOver; cover the autofill screen and the export, restore and browser import dialogs; check other accent colours
- [ ] Onboarding tour

- [x] Logins of one domain grouped, with subdomains inside
- [x] Website icons (off by default, fetched from each site, encrypted cache)
- [x] Icons fetched for all entries, kept when a site is unreachable, shared by sync

## 4. Authenticator
- [x] Live codes, countdown, tap to copy, next-code preview
- [x] Add by secret, `otpauth://` link, Google Authenticator export, Aegis plain JSON
- [x] Rename, delete (keeps the login if the entry has one), export links (with warning)
- [x] HOTP (next code) and Steam codes
- [x] QR scan of authenticator codes with the camera (`mobile_scanner`)
- [ ] QR from a screenshot/image on desktop
- [ ] Manual reorder (currently alphabetical)
- [ ] Encrypted Aegis import (asks the user to export unencrypted)

## 5. Recovery codes
- [x] Paste, view hidden by default, reveal, copy, mark used, low warning, save remaining as a file

## 6. Generator
- [x] EFF 7776-word list, passphrase options, real entropy, session history, "Use this password" into a new entry

## 7. Expiry reminders
- [x] Planner (14/7/1 days before, on expiry, overdue; 09:00 local; stable ids; names hidden by default)
- [x] Re-planned on every vault change and on unlock; stale ones cleared once per run
- [~] Android and macOS scheduling (`flutter_local_notifications` + time zones). Needs a check that a reminder actually fires.
- [!] Windows/Linux cannot schedule through this plugin; reminders there would need a background service. Not done.

## 8. Navigation
- [x] Decision: keep the index shell, no `go_router` (see docs/architecture.md). The lock screen is structural (`SessionGate`), so no route guard is needed.
- [x] Five tabs on phones (Vault, Authenticator, Generator, Health, Sync); Settings behind the top-bar gear

## 9. LAN sync
- [x] Device identity (X25519) and trusted devices, stored inside the encrypted vault
- [x] Discovery by UDP broadcast (LocalSend-style); connect by IP as a fallback
- [x] Pairing with a 6-digit code compared on both screens (man-in-the-middle test included)
- [x] Mutually authenticated channel: static + ephemeral X25519, HKDF, XChaCha20-Poly1305 with counter nonces (tamper, replay, impersonation tests)
- [x] Item-level merge: last-writer-wins, tombstones (180-day retention); commutative/associative/idempotent tests
- [x] Sync screen: visibility toggle, nearby, pair/sync, trusted devices, revoke, rename, conflict report
- [x] Real TCP loopback tests
- [x] Two real devices on the same Wi-Fi
- [ ] Automatic background sync (currently manual "Sync" per device)

## 10. Backups
- [x] Backups are the encrypted vault file; newest 10 kept; version list; restore with that backup's password (then locks)
- [x] Folder target (works with any synced folder: Google Drive desktop, iCloud, OneDrive)
- [x] Automatic backup on unlock when due (daily / weekly / monthly)
- [x] Google Drive REST client (`appDataFolder`) with offline / revoked / quota handling, tested with a mock HTTP client
- [!] Google sign-in: needs OAuth client ids in your Google Cloud project (docs/google-drive.md). Folder backups work meanwhile.
- [ ] Folder backups on Android (needs the storage-access-framework folder picker)

## 11. Platform and release
- [x] Android: minSdk 24, compileSdk 37, camera / notifications / biometrics / network permissions, desugaring; release APK builds and runs on the Nokia 6.1
- [x] macOS: entitlements for files, camera, network; builds and e2e passes
- [x] CI: analyze, tests, coverage gates, goldens on macOS, e2e on macOS/Windows/Linux/Android emulator, release artifacts on tags
- [!] Linux (Omarchy) and Windows: never built here (needs those machines). CI jobs added.
- [x] App icon (Android adaptive, macOS, Windows; regenerate with `tool/make_icons_test.dart`)
- [ ] Splash screens and Linux desktop icon
- [ ] Packaging: DMG, MSIX, AppImage/AUR, AAB
- [!] Code signing and notarisation (needs certificates and accounts)
- [ ] Reproducible builds

## 14. Import from browsers
- [x] Guided "From browser" flow with per-browser export steps (Edge, Chrome, Brave, Firefox, Safari)
- [x] Browser CSVs import through the existing importer; source recognised from the header
- [x] Direct read of Edge/Chrome/Brave on macOS (sqlite3 + Keychain + AES-128-CBC), pure core unit-tested
- [x] Graceful fallback: if the direct read is blocked, the export guides still work
- [x] macOS app sandbox turned off so the direct read works; old vault copied to the new location
- [x] Browser import tried against real data

## 15. QR pairing
- [x] Show a one-time code on either device, scan with the other; no IP or 6-digit code to type
- [x] Code pins the device key, expires in 2 minutes, works once; showing device confirms before sharing
- [x] Camera scanning enabled on macOS
- [x] Pairing by scanning tried on real devices

## 13. Autofill
- [x] Android autofill service: finds login fields (Kotlin, 10 JUnit tests), "Fill with Kavach" opens Kavach on the shared engine, unlock, pick, fill
- [x] App matching pinned to package + signing certificate; websites by registrable domain, only from known browsers
- [x] Use a different login once, with a warning, then remember it for that app/site
- [x] Save prompt (Android's own) → save new login or update the password (resets expiry); two-step logins handled
- [x] Settings › Autofill: status and a shortcut to Android's setting
- [~] In Chrome on a real phone, "Fill with Kavach" appears and opens the fill screen; the fill itself, the save prompt and native apps still to be confirmed
- [x] Tell the user when Chrome is still set to "Autofill with Google" (Chrome then never asks Kavach)
- [ ] Inline keyboard suggestions (Android 11+)
- [x] Desktop: browser extension for Chrome and Edge on macOS (docs/browser-extension.md)
- [ ] Browser extension: Firefox, Windows, Linux; ship the helper inside the app
- [ ] Windows/Linux auto-type hotkey
- [!] macOS Credential Provider extension (needs Apple developer account)

## 12. Quality and trust
- [x] Coverage gate in CI (`tool/coverage_gate.dart`: `lib/core` ≥ 90%, `lib/` ≥ 85%)
- [x] SECURITY.md (threat model, disclosure), PRIVACY.md (no telemetry, network use), CONTRIBUTING.md, issue and PR templates
- [x] Dependency list with reasons (docs/dependencies.md); versions locked by `pubspec.lock`; unused `cupertino_icons` removed
- [!] Independent security review before 1.0
