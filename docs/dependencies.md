# Dependencies

Versions are locked by the committed `pubspec.lock`; CI builds from it.
Run `flutter pub outdated` before each release and read changelogs of any
security-relevant package before upgrading.

| Package | Why | Notes |
| --- | --- | --- |
| cryptography | Argon2id, XChaCha20-Poly1305, X25519, HKDF, SHA-256 | Security-critical. Pure Dart. |
| crypto | HMAC-SHA1/256/512 for TOTP/HOTP | Dart team |
| unorm_dart | NFKC normalisation of master passwords | |
| flutter_bloc, bloc, bloc_concurrency | State management | |
| freezed_annotation, json_annotation, equatable | Immutable models | |
| path_provider | App data folder | Flutter team |
| sutra_ui | Design system | Sibling repository |
| lucide_icons_flutter | Icons | Font only |
| local_auth | Biometric prompt | Flutter team |
| flutter_secure_storage | Keystore/Keychain for biometric unlock | Security-relevant |
| flutter_local_notifications, timezone, flutter_timezone | Expiry reminders | |
| file_selector | Open/save dialogs, backup folder | Flutter team |
| share_plus | Save files on mobile via the share sheet | |
| mobile_scanner | QR scanning (Android, macOS) | Uses camera |
| http | Google Drive REST client | Dart team; not called unless Drive is enabled |

No dependency is used for analytics, ads or crash reporting.
