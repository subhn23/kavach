# Browser extension (Chrome and Edge on macOS)

## Set up

1. Build and register the helper (run again after updating Kavach):
   ```sh
   tool/install_browser_extension.sh
   ```
2. In `chrome://extensions` (or `edge://extensions`) turn on **Developer mode**,
   choose **Load unpacked** and pick the `browser_extension/` folder.
3. In Kavach, unlock and turn on **Settings › Browsers › Browser extension**.
4. Click the Kavach icon in the browser, choose **Pair**, then allow it in
   Kavach if the two codes match.
5. Reload tabs that were already open.

By default Kavach locks when it is left, which can happen when the browser
covers it. The settings card offers to keep it unlocked; idle auto-lock still
applies, and using the extension does not count as activity.

## Use

- Open the popup and choose **Fill**. **Code** copies a one-time code.
- After you sign in or change a password, the icon shows **+**. Open it to save.
  Check that the sign-in worked first: a mistyped password is offered too.

## How it works

`extension ── native messaging ──▶ helper ── Unix socket ──▶ Kavach`

The browser starts the helper only for the extension id listed in its manifest.
The socket (`browser.sock`, owner-only) exists only while the vault is unlocked
and the setting is on. There is no network port.

## Limits

- Only the top page is filled, not sign-in forms inside frames.
- Sites that sign in without a form, button or Enter key are not noticed.
- Firefox, Safari, Windows and Linux are not supported yet.

## Tests

```sh
flutter test test/features/browser
node --test browser_extension/test/*.test.js
```
