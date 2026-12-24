import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/core/platform/gateways.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/platform/launcher_icon.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../load_fonts.dart';
import '../support/harness.dart';

class _FakeIcon implements LauncherIcon {
  final used = <String>[];
  @override
  Future<void> use(String accentId) async => used.add(accentId);
}

String _read(String path) =>
    File('android/app/src/main/$path').readAsStringSync();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadKavachFonts);

  test(
    'asks Android for the preset icon, cobalt for a custom colour',
    () async {
      final asked = <Object?>[];
      const channel = MethodChannel('dev.kavach/launcher_icon');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            asked.add(call.arguments);
            return null;
          });
      const icon = PlatformLauncherIcon(isAndroid: true);
      await icon.use('teal');
      await icon.use('custom');
      await icon.use('no-such-colour');
      expect(asked, ['teal', 'cobalt', 'cobalt']);
    },
  );

  testWidgets('the app sends the accent after unlock and on change', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = VaultRepository(
      store: InMemoryVaultStore(),
      crypto: VaultCrypto(params: KdfParams.testOnly),
    );
    await t.runAsync(() async {
      await repo.create('correct horse battery staple');
      repo.lock();
    });
    final icon = _FakeIcon();
    await t.pumpWidget(
      KavachApp(
        services: AppServices(
          repository: repo,
          clipboardApi: FakeClipboardApi(),
          launcherIcon: icon,
        ),
      ),
    );
    await settle(t);
    await typeInto(t, 'unlock-password', 'correct horse battery staple');
    await tapKey(t, 'unlock-submit');
    await settle(t);
    expect(icon.used.last, 'cobalt');
    await tapKey(t, 'open-settings');
    await settle(t);
    await tapKey(t, 'accent-teal');
    await settle(t);
    expect(icon.used.last, 'teal');
  });

  // The Android resources must keep step with the presets the app offers.
  test('every preset has a launcher alias, icon and matching colour', () {
    final manifest = _read('AndroidManifest.xml');
    final colors = _read('res/values/colors.xml');
    final kotlin = _read('kotlin/dev/kavach/kavach/LauncherIcons.kt');
    for (final p in SuAccents.all) {
      final name = '${p.id[0].toUpperCase()}${p.id.substring(1)}';
      final icon = p.id == 'cobalt' ? 'ic_launcher' : 'ic_launcher_${p.id}';
      final alias = RegExp(
        '<activity-alias\\s+android:name="\\.Launcher$name"[^>]*>',
      ).firstMatch(manifest)?[0];
      expect(alias, isNotNull, reason: p.id);
      expect(alias, contains('android:icon="@mipmap/$icon"'));
      expect(alias, contains('android:enabled="${p.id == 'cobalt'}"'));
      final hex = p.seed.toARGB32().toRadixString(16).substring(2);
      expect(
        colors.toUpperCase(),
        contains('NAME="${icon}_BACKGROUND">#$hex<'.toUpperCase()),
      );
      expect(_read('res/mipmap-anydpi-v26/$icon.xml'), contains(icon));
      expect(
        File('android/app/src/main/res/mipmap-mdpi/$icon.png').existsSync(),
        isTrue,
      );
      expect(kotlin, contains('"${p.id}"'));
    }
    // Launchers skip the one filter with a data element: it is only there so
    // that `flutter run` can find the activity.
    final shown = RegExp('<intent-filter>.*?</intent-filter>', dotAll: true)
        .allMatches(manifest)
        .map((m) => m[0]!)
        .where((f) => f.contains('android.intent.category.LAUNCHER'))
        .toList();
    expect(shown.where((f) => !f.contains('<data ')).length, 8);
    expect(shown.where((f) => f.contains('<data ')).length, 1);
  });
}
