# Privacy

Kavach has **no accounts, no servers, no analytics, no crash reporting and no
telemetry**. The developers never receive anything from your device.

## When Kavach uses the network

| Feature | Off by default? | What is sent | Where |
| --- | --- | --- | --- |
| LAN sync | Yes, turned on in the Sync tab | A broadcast with this device's name, a key id and a port (UDP 53321); then your vault, end-to-end encrypted, to devices you approved (TCP 53320) | Only your local network |
| Backups | Yes, you choose a folder | A copy of the encrypted vault file | The folder you pick (which your cloud drive app may upload) |
| Google Drive backup | Not enabled in this build | The encrypted vault file, into the app's hidden Drive folder | Google Drive |

Nothing else makes network requests. The Android app declares the `INTERNET`
permission only because LAN sync uses sockets.

## Permissions

- **Camera** (Android, macOS): only to scan authenticator QR codes. Frames are not stored.
- **Notifications**: expiry reminders, scheduled on the device. Entry names are hidden in them by default.
- **Biometrics**: optional unlock. The OS performs the check; Kavach never sees fingerprint or face data.
- **Files**: only the files and folders you pick for import, export and backup.

## Browser extension (macOS)

The extension notices sign-ins on pages you visit so it can offer to save them.
They go only to Kavach on the same computer. Nothing is sent over the network.

## Autofill (Android)

When Kavach is your autofill service, Android tells it which app or website
is showing a login form. Kavach uses that only to find matching logins in
your vault, on the device. It never sends it anywhere, and it fills nothing
until you unlock and choose.

## Website icons

Off by default. When you turn on **Show website icons**, Kavach asks each
website in your vault for its own icon over HTTPS. Those sites (and your
network) see the request. No icon service or other third party is used. The
cache is encrypted and deleted when you turn the option off.
When you sync with a paired device, icons are sent over the encrypted channel so
a device that cannot reach a site can still show its icon; a device with the
option off ignores them.

## Data on your device

- `vault.kvch` and `vault.kvch.bak`: your encrypted vault and its previous version.
- `settings.json`: appearance, lock timing, reminder days, backup folder. No secrets.
- With biometric unlock on: the master password in the OS keystore.
