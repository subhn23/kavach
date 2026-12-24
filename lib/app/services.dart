import 'dart:math';

import '../core/crypto/vault_crypto.dart';
import '../core/platform/clipboard_service.dart';
import '../core/platform/gateways.dart';
import '../features/browser/browser_server.dart';
import '../features/autofill/autofill_platform.dart';
import '../features/icons/icon_fetcher.dart';
import '../features/icons/site_icons.dart';
import '../features/reminders/reminder_planner.dart';
import '../features/transfer/chromium_import.dart';
import '../features/settings/settings_store.dart';
import '../features/sync/sync_service.dart';
import '../features/vault/data/vault_repository.dart';

/// Everything the UI needs from the outside world, in one place, so tests can
/// swap any of it.
class AppServices {
  AppServices({
    required this.repository,
    ClipboardApi? clipboardApi,
    SettingsStore? settingsStore,
    this.notifier,
    VaultCrypto? crypto,
    DateTime Function()? clock,
    String Function()? newId,
    this.files = const NoFiles(),
    this.biometrics = const NoBiometrics(),
    this.screen = const NoScreenGuard(),
    this.launcherIcon = const NoLauncherIcon(),
    this.browser,
    this.qr,
    this.syncFactory,
    this.autofill = const NoAutofill(),
    this.browsers = const NoBrowserCredentials(),
    this.iconFetcher,
    IconStore? iconStore,
    this.vaultLocation = 'the Kavach data folder on this device',
  }) : iconStore = iconStore ?? InMemoryIconStore(),
       clipboard = ClipboardService(clipboardApi ?? SystemClipboard()),
       settingsStore = settingsStore ?? InMemorySettingsStore(),
       crypto = crypto ?? VaultCrypto(useIsolate: true),
       clock = clock ?? (() => DateTime.now().toUtc()),
       newId = newId ?? _randomId;

  final VaultRepository repository;
  final ClipboardService clipboard;
  final SettingsStore settingsStore;
  final ReminderNotifier? notifier;

  /// Lives as long as the app, not the unlocked session: reminders must stay
  /// scheduled while the vault is locked.
  late final ReminderSync? reminders = notifier == null
      ? null
      : ReminderSync(notifier!);
  final VaultCrypto crypto;
  final DateTime Function() clock;
  final String Function() newId;
  final FileGateway files;
  final BiometricGate biometrics;
  final ScreenGuard screen;
  final LauncherIcon launcherIcon;

  /// Null where the browser extension is not supported.
  final BrowserConnection? browser;

  /// Null when this device cannot scan QR codes.
  final QrScanner? qr;

  /// The Android autofill service bridge.
  final AutofillPlatform autofill;

  /// Reads saved logins from installed browsers (macOS only).
  final BrowserCredentialReader browsers;

  /// Builds the LAN sync engine for an unlocked vault; null disables sync.
  final SyncEngine Function(VaultRepository repo, void Function() onChanged)?
  syncFactory;

  /// Null when website icons are not available.
  final IconFetcher? iconFetcher;
  final IconStore iconStore;

  /// Where the vault file lives, for the recovery kit.
  final String vaultLocation;

  static String _randomId() {
    final r = Random.secure();
    return List.generate(
      16,
      (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}
