# Security policy

Kavach stores passwords, API keys, authenticator secrets and recovery codes.
Please report security problems privately.

## Reporting a vulnerability

- Use GitHub's **private vulnerability reporting** on this repository
  ("Security" tab, "Report a vulnerability"). Do not open a public issue.
- Include the version or commit, platform, and steps to reproduce.
- Expect an acknowledgement within 7 days. We aim to ship a fix within 90 days
  and will credit you unless you ask us not to.

## Supported versions

Until 1.0, only the latest release gets fixes.

## Threat model

### What Kavach protects against

| Threat | Protection |
| --- | --- |
| Someone copies the vault file (stolen laptop, cloud folder, backup) | Argon2id (19 MiB, 2 passes) + XChaCha20-Poly1305. Without the master password the file reveals nothing but its size and KDF parameters. |
| The file is altered or truncated | The header is authenticated (AAD) and the ciphertext has a Poly1305 tag. Any change fails to open; the previous version is kept as `.bak`. |
| Someone uses an unlocked, unattended device | Auto-lock after inactivity (default 5 min) and when the app goes to the background. |
| Shoulder-surfing and screen capture | Secrets hidden until revealed; `FLAG_SECURE` on Android while unlocked (blocks screenshots, recordings and the recents thumbnail). |
| Copied secrets lingering on the clipboard | Cleared after 30 s by default, only if the clipboard still holds what Kavach put there. |
| A device on the same Wi-Fi intercepting sync | Mutually authenticated X25519 key exchange (static + ephemeral keys, forward secrecy) and XChaCha20-Poly1305 per message with counter nonces. New devices must be approved by comparing a 6-digit code on both screens. |
| A backup provider reading backups | Only the encrypted vault file is uploaded. |
| CSV injection when an export is opened in a spreadsheet | Cells starting with `= + - @` are escaped. |

### What it does not protect against

- **Malware or an attacker with control of your unlocked device** (keyloggers,
  memory scraping, a compromised OS). No password manager can.
- **A weak or reused master password.** It is the only key. Kavach enforces 12+
  characters and a strength estimate but cannot stop a guessable phrase.
- **Forgetting the master password.** There is no recovery and no back door.
- **Device unlock trade-off.** See "Device unlock" below.
- **Memory hygiene in Dart.** Keys are destroyed on lock, but Dart strings are
  immutable and garbage-collected, so copies of secrets may stay in memory
  until overwritten.
- **Plain exports.** CSV/JSON exports are unencrypted by design and the app warns
  before writing them.
- **Sync conflict resolution** is last-writer-wins per entry: if two devices edit
  the same entry offline, the older edit is replaced (and reported).
- **Deleted entries on devices that stay offline for more than 180 days** can come
  back on their next sync, because deletion markers are kept for 180 days.

## Browser extension

Off by default. While on and unlocked, programs running as you can open
Kavach's local socket, so a browser must first be paired (you compare a 6-digit
code) and then presents a random token; the vault keeps only its hash. A
password is released only to a page whose domain matches the entry, over HTTPS
or on the local network.

Limits:

- Malware running as you can read the token from the browser's profile. This is
  within "control of your unlocked device" above.
- Matching is by main domain, without the full Public Suffix List, so sites
  sharing one (some hosting services) are offered each other's logins. The exact
  host is listed first and you choose.
- A captured sign-in waits in the browser's memory for up to 5 minutes until you
  save or dismiss it.
- The extension reads the sign-in fields of pages you visit, to offer saving.

## Cryptography summary

- KDF: Argon2id, 19 MiB memory, 2 iterations, 1 lane (OWASP minimum),
  16-byte random salt. Vaults made with weaker parameters are re-encrypted with
  the current ones on unlock. Master passwords are NFKC-normalised.
- Vault cipher: XChaCha20-Poly1305, 24-byte random nonce per write,
  header authenticated as associated data. Format `KVCH` v1 is frozen by a
  golden test.
- Sync: X25519; `keys = HKDF-SHA256(DH(e_i,e_r) | DH(e_i,s_r) | DH(s_i,e_r))`
  salted with a hash of all four public keys; separate keys per direction;
  64-bit counter nonces reject reordering and replay.
- Implementations: `package:cryptography` (pure Dart). No custom primitives.

## Status

Kavach has **not** had an independent security review yet. One is planned
before 1.0. Until then, treat it as beta software and keep an independent
backup of anything critical.

## QR pairing

The code holds the showing device's address, public key and a one-time secret
that is mixed into the session keys. It is valid once, for two minutes, and the
showing device still asks before pairing. Anyone who can photograph the screen
could try to use it, so do not show it in a shared or recorded space.

## macOS is not sandboxed

See docs/browser-import.md.

## Device unlock

When turned on, the master password is kept in the platform's secure storage and
read after a fingerprint, face or screen-lock check made by the app. Anyone who
knows the device's PIN or pattern can therefore open the vault, and the check is
not bound to a hardware key. Leave it off if that is not acceptable.
