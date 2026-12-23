# Importing from other browsers and managers

Settings › Your data has two buttons:

- **Import** — pick a CSV/JSON you already have (Bitwarden, 1Password, a Kavach
  export, or any browser export).
- **From browser** — a guided flow with per-browser steps, plus (on macOS) the
  option to read Edge/Chrome/Brave directly.

## Guided CSV (all platforms, all browsers)

`BrowserGuide` (lib/features/transfer/browser_import.dart) holds the exact
export steps for Edge, Chrome, Brave, Firefox and Safari/macOS Passwords. The
files they produce are plain CSV and go through the existing `Importer`; the
browsers' column names are already covered by its aliases. Imported entries get
fresh ids, so they only ever add. The import summary names the likely source
("a Chrome, Edge or Brave export", etc.) from the CSV header.

**The exported file is plain text.** Kavach imports it into the encrypted vault;
the user must then delete the file and empty the Trash. The UI says so.

## Direct read (macOS, Chromium browsers)

`MacBrowserReader` (lib/platform/mac_browser_reader.dart) reads Edge/Chrome/Brave
without an export:

1. Find profiles under `~/Library/Application Support/<browser>` that have a
   `Login Data` SQLite file.
2. Copy it (and any `-wal`/`-shm`) to a temp dir and read rows with
   `/usr/bin/sqlite3 -json`.
3. Get the browser's Safe Storage password from the login Keychain with
   `/usr/bin/security` — **this shows the user a permission prompt**; nothing is
   read until they allow it.
4. Derive the AES key (PBKDF2-HMAC-SHA1, salt `saltysalt`, 1003 iterations,
   128-bit) and decrypt each `password_value` (AES-128-CBC, IV = 16 spaces,
   `v10`/`v11` prefix). `ChromiumCrypto` is the pure, unit-tested core.

### No App Sandbox on macOS

The macOS app is **not** sandboxed, because the sandbox blocks reading another
app's files and Keychain items. The trade-off: macOS no longer confines what
Kavach itself can reach. The Keychain prompt still gates each browser's key. It
names `security` (the system tool that asks on Kavach's behalf): choose
**Allow**, not Always Allow, or other programs using that tool could read the key
without asking.

Vaults created by earlier sandboxed builds are copied on first start from
`~/Library/Containers/dev.kavach.kavach/…` to `~/Library/Application Support/
dev.kavach.kavach` (`lib/platform/sandbox_migration.dart`); originals are kept.

The guided CSV path works on every platform.
