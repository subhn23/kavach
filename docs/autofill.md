# Autofill

## Android (built)

```
other app ──► Android ──► KavachAutofillService (Kotlin)
                            │ finds username/password fields (FieldParser)
                            │ offers one item: "Fill with Kavach"
                            ▼
                       AutofillActivity (Kotlin, FLAG_SECURE)
                            │ shared Flutter engine (EngineHolder)
                            ▼
                       Dart: unlock if needed → AutofillScreen
                            │ pick a login / save or update
                            ▼
                       Dataset back to Android → fields filled
```

- **The service never reads the vault.** It only finds fields and asks
  Android to open Kavach. Everything else happens in Dart after unlock.
- **Matching** (`lib/features/autofill/domain/autofill_matcher.dart`):
  - Apps match only an entry linked to the same package name **and** signing
    certificate (`android:<package>:<sha256>`), so a look-alike app signed by
    someone else gets nothing.
  - Websites match by registrable domain (`accounts.google.com` ~ `google.com`),
    and only when the request comes from a known browser, because any app can
    claim a web domain in its own views.
  - Using a login in a new app or site asks first, then remembers it.
- **Saving:** Android shows its own "Save to Kavach?" prompt. If you accept,
  Kavach opens (unlock if needed) and saves a new login, or offers to update the
  password of the existing one for that username (which also resets expiry).
  Needs Android 9+; filling works on Android 8+.
- **Turning it on:** Kavach › Settings › Autofill › "Turn on in Android settings".
  In Chrome also enable Settings › Autofill services › "Autofill using another service".

Tests: Dart (matcher, fill/save screens, app flow) and Kotlin JUnit
(`android/app/src/test/.../FieldParserTest.kt`, run with
`cd android && ./gradlew :app:testDebugUnitTest`).

Limits: some apps draw their own text fields (games, some banking apps, Flutter
apps without autofill hints) and cannot be filled by any password manager.

## Other platforms (proposed)

| Platform | Best route | How it would work |
| --- | --- | --- |
| **Chrome / Edge / Brave / Firefox on macOS, Windows, Linux** | **Browser extension + native messaging** | A WebExtension detects login forms and asks the installed Kavach desktop app over the browser's native-messaging pipe (stdin/stdout, no network port). Kavach checks the extension id, matches by domain with the same matcher, shows its own confirm/unlock window, and returns only the chosen login. One extension covers all three desktop OSes and all Chromium browsers; Firefox needs a second manifest. This is how 1Password, Bitwarden desktop and KeePassXC-Browser do it. |
| **macOS, all apps + Safari** | **Credential Provider extension** (AutoFill Passwords) | macOS 14+ lets a password manager appear in the system AutoFill list (System Settings › Passwords › AutoFill). Needs a small Swift app extension (`ASCredentialProviderViewController`) and an App Group to read a shared, still-encrypted vault; unlock with Touch ID inside the extension. Requires a paid Apple developer account and signing. Also gives passkey support later. |
| **Windows desktop apps** | **Global hotkey "auto-type"** | Windows has no autofill API for other password managers. KeePass-style auto-type: press a hotkey in any login window, Kavach reads the window title/process, suggests the matching entry, and types username ⇥ password with `SendInput`. |
| **Linux (Omarchy / Hyprland, Wayland)** | **Browser extension + auto-type** | Same extension as above for browsers. For apps, a hotkey bound in Hyprland (`bind = SUPER, P, exec, kavach --autotype`) that shows a picker and types with `wtype`/`ydotool` (Wayland blocks normal key injection; these tools are the sanctioned way). |
| **iOS/iPadOS** (if ever) | Credential Provider extension | Same Swift extension as macOS. |

Suggested order: **browser extension first** (one piece of work covers your
Mac, Windows laptop/workstation and Omarchy laptop in every browser), then
**Windows/Linux auto-type** for desktop apps, then the **macOS Credential
Provider** once there is an Apple developer account.
