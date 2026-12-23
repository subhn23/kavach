# Google Drive backup: status and setup

## Status

The Drive client (`lib/features/backup/google_drive_target.dart`) is
implemented and tested against recorded API behaviour: listing, multipart
upload into the hidden `appDataFolder`, download, delete, and mapping of
offline, signed-out/revoked (401) and quota (403 `storageQuotaExceeded`)
errors.

**Sign-in is not wired up**, because it needs OAuth client ids registered to
the project owner's Google Cloud project, and those cannot be created from the
code. Until then the app offers folder backups: choose a folder that the Google
Drive desktop app (or iCloud Drive, OneDrive, Syncthing) syncs and you get the
same result without Kavach ever talking to Google.

## What is needed to enable it

1. In Google Cloud Console create a project, enable the **Drive API**, and set
   up the OAuth consent screen with the single scope
   `https://www.googleapis.com/auth/drive.appdata` (non-sensitive: the app sees
   only its own hidden folder, never your files).
2. Create OAuth clients:
   - **Android**: package `dev.kavach.kavach` and the SHA-1 of your signing key.
   - **macOS / iOS**: bundle id; add the reversed client id as a URL scheme.
   - **Windows / Linux**: a "Desktop app" client (loopback redirect, PKCE).
3. Add a sign-in package (`google_sign_in` on Android/macOS; a loopback PKCE
   flow for Windows/Linux) and pass its access-token getter to
   `GoogleDriveTarget(tokenProvider)`. Store only the refresh token, in
   `flutter_secure_storage`.
4. Add "Google Drive" as a target choice in `BackupSection`.

The uploaded file is the encrypted vault, so Google never receives anything
readable.
