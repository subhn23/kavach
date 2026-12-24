import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/features/autofill/autofill_platform.dart';
import 'package:kavach/features/transfer/chromium_import.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/core/platform/clipboard_service.dart';
import 'package:kavach/core/platform/gateways.dart';
import 'package:kavach/features/reminders/reminder_planner.dart';
import 'package:kavach/features/settings/app_settings.dart';
import 'package:kavach/features/settings/settings_cubit.dart';
import 'package:kavach/features/settings/settings_store.dart';
import 'package:kavach/features/vault/bloc/vault_bloc.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:sutra_ui/sutra_ui.dart';

final fixedNow = DateTime.utc(2026, 6, 1, 12);

class FakeClipboardApi implements ClipboardApi {
  String? text;
  @override
  Future<String?> read() async => text;
  @override
  Future<void> write(String t) async => text = t;
  @override
  Future<void> clear() async => text = '';
}

class FakeFiles implements FileGateway {
  ({String name, Uint8List bytes})? toPick;
  final saved = <String, Uint8List>{};
  @override
  Future<({String name, Uint8List bytes})?> pick() async => toPick;
  @override
  Future<void> save(String name, Uint8List bytes) async => saved[name] = bytes;
  String? directory;
  @override
  Future<String?> pickDirectory() async => directory;
}

class FakeBiometrics implements BiometricGate {
  bool available = true;
  String? stored;
  bool refuse = false;
  @override
  Future<void>? activePrompt;
  @override
  Future<bool> get isAvailable async => available;
  @override
  Future<bool> get isEnabled async => stored != null;
  @override
  Future<bool> enable(String password) async {
    stored = password;
    return true;
  }

  @override
  Future<void> disable() async => stored = null;
  @override
  Future<String?> unlock() async => refuse ? null : stored;
}

class Harness {
  Harness._(
    this.services,
    this.vault,
    this.settings,
    this.clipboard,
    this.files,
    this.biometrics,
    this.settingsStore,
  );

  final AppServices services;
  final VaultBloc vault;
  final SettingsCubit settings;
  final FakeClipboardApi clipboard;
  final FakeFiles files;
  final FakeBiometrics biometrics;
  final InMemorySettingsStore settingsStore;

  static int _n = 0;

  static Future<Harness> create({
    List<VaultEntry> entries = const [],
    QrScanner? qr,
    AutofillPlatform autofill = const NoAutofill(),
    BrowserCredentialReader browsers = const NoBrowserCredentials(),
  }) async {
    final store = InMemoryVaultStore();
    final repo = VaultRepository(
      store: store,
      crypto: VaultCrypto(params: KdfParams.testOnly),
    );
    await repo.create('correct horse battery staple');
    if (entries.isNotEmpty) await repo.upsertMany(entries);
    final clip = FakeClipboardApi();
    final files = FakeFiles();
    final bio = FakeBiometrics();
    final sStore = InMemorySettingsStore();
    final services = AppServices(
      repository: repo,
      clipboardApi: clip,
      settingsStore: sStore,
      crypto: VaultCrypto(params: KdfParams.testOnly),
      clock: () => fixedNow,
      newId: () => 'new${_n++}',
      files: files,
      biometrics: bio,
      qr: qr,
      autofill: autofill,
      browsers: browsers,
    );
    final vault = VaultBloc(repo, clock: () => fixedNow)
      ..add(const VaultEvent.started());
    final settings = SettingsCubit(
      sStore,
      initial: const AppSettings(clipboardClearSeconds: 0),
    );
    return Harness._(services, vault, settings, clip, files, bio, sStore);
  }

  Widget wrap(Widget child, {Brightness brightness = Brightness.light}) =>
      RepositoryProvider.value(
        value: services,
        child: SuApp(
          brightness: brightness,
          home: MultiBlocProvider(
            providers: [
              BlocProvider.value(value: vault),
              BlocProvider.value(value: settings),
            ],
            child: Builder(
              builder: (context) => ColoredBox(
                color: SuTheme.of(context).background,
                child: child,
              ),
            ),
          ),
        ),
      );

  Future<void> pump(
    WidgetTester t,
    Widget child, {
    Size size = const Size(1280, 900),
    Brightness brightness = Brightness.light,
  }) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(services.clipboard.dispose);
    addTearDown(vault.close);
    addTearDown(settings.close);
    await t.pumpWidget(wrap(child, brightness: brightness));
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Lets real async work finish (bloc writes go through real Argon2 + crypto).
Future<void> settle(WidgetTester t, {int rounds = 4}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> typeInto(WidgetTester t, String key, String text) async {
  final f = find.descendant(
    of: find.byKey(Key(key)),
    matching: find.byType(EditableText),
  );
  await t.ensureVisible(f);
  await t.enterText(f, text);
  await t.pump();
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.ensureVisible(f);
  // Let any scroll-into-view finish: a moving list ignores taps.
  // One frame starts the scroll animation, the next finishes it.
  await t.pump();
  await t.pump(const Duration(milliseconds: 300));
  await t.tap(f);
  await t.pump();
}

VaultEntry entry(
  String id,
  String title, {
  String username = '',
  String password = '',
  EntryType type = EntryType.login,
  List<String> tags = const [],
  bool favorite = false,
  DateTime? expiresAt,
  String? totpUri,
  String notes = '',
  int? rotationDays,
  String url = '',
}) => VaultEntry(
  id: id,
  title: title,
  updatedAt: fixedNow,
  username: username,
  password: password,
  type: type,
  tags: tags,
  favorite: favorite,
  expiresAt: expiresAt,
  totpUri: totpUri,
  notes: notes,
  rotationDays: rotationDays,
  url: url,
);

class FakeScreen implements ScreenGuard {
  final calls = <bool>[];
  @override
  Future<void> setSecure(bool secure) async => calls.add(secure);
}

class FakeReminderNotifier implements ReminderNotifier {
  final scheduled = <int, Reminder>{};
  int cancelAllCalls = 0;
  @override
  Future<void> schedule(Reminder r) async => scheduled[r.id] = r;
  @override
  Future<void> cancel(int id) async => scheduled.remove(id);
  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }
}

class FakeQr implements QrScanner {
  String? result;
  @override
  Future<String?> scan(BuildContext context) async => result;
}
