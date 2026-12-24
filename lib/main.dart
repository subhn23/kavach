import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/services.dart';
import 'core/crypto/vault_crypto.dart';
import 'features/browser/browser_server.dart';
import 'features/autofill/autofill_platform.dart';
import 'features/icons/icon_fetcher.dart';
import 'features/icons/site_icons.dart';
import 'features/settings/settings_store.dart';
import 'features/sync/discovery.dart';
import 'features/sync/sync_service.dart';
import 'features/vault/data/vault_repository.dart';
import 'features/vault/data/vault_store.dart';
import 'features/transfer/chromium_import.dart';
import 'platform/biometric_gate.dart';
import 'platform/file_gateway.dart';
import 'platform/launcher_icon.dart';
import 'platform/mac_browser_reader.dart';
import 'platform/notifier.dart';
import 'platform/qr_scanner.dart';
import 'platform/sandbox_migration.dart';
import 'platform/screen_guard.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationSupportDirectory();
  await dir.create(recursive: true);
  if (Platform.isMacOS) {
    final home = Platform.environment['HOME'];
    final id = dir.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    try {
      await migrateFromSandbox(
        from: Directory(
          '$home/Library/Containers/$id/Data/Library/Application Support/$id',
        ),
        to: dir,
      );
    } on FileSystemException catch (e) {
      debugPrint('Could not copy the old vault: ${e.message}');
    }
  }
  final crypto = VaultCrypto(useIsolate: true);
  final repository = VaultRepository(
    store: FileVaultStore(File('${dir.path}/vault.kvch')),
    crypto: crypto,
  );
  final mobile = Platform.isAndroid || Platform.isIOS;
  runApp(
    KavachApp(
      services: AppServices(
        repository: repository,
        crypto: crypto,
        settingsStore: FileSettingsStore(File('${dir.path}/settings.json')),
        notifier: LocalNotifier(),
        files: PlatformFiles(),
        biometrics: DeviceBiometricGate(),
        screen: PlatformScreenGuard(),
        launcherIcon: const PlatformLauncherIcon(),
        // Chrome and Edge on macOS so far.
        browser: Platform.isMacOS
            ? BrowserServer('${dir.path}/browser.sock')
            : null,
        qr: mobile || Platform.isMacOS ? CameraQrScanner() : null,
        autofill: Platform.isAndroid ? AndroidAutofill() : const NoAutofill(),
        browsers: Platform.isMacOS
            ? const MacBrowserReader()
            : const NoBrowserCredentials(),
        iconFetcher: IconFetcher(),
        iconStore: FileIconStore(File('${dir.path}/icons.bin')),
        vaultLocation: '${dir.path}/vault.kvch',
        syncFactory: (repo, onChanged) => SyncService(
          repo,
          defaultName: _deviceName(),
          discovery: UdpDiscovery(),
          onChanged: onChanged,
        ),
      ),
    ),
  );
}

String _deviceName() {
  try {
    final h = Platform.localHostname.split('.').first.trim();
    if (h.isNotEmpty) return h;
  } catch (_) {}
  return Platform.operatingSystem;
}
