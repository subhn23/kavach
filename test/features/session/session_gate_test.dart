import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/session/bloc/session_bloc.dart';
import 'package:kavach/features/session/view/session_gate.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../load_fonts.dart';

const _pw = 'correct horse battery staple';

VaultRepository _repo([InMemoryVaultStore? store]) => VaultRepository(
  store: store ?? InMemoryVaultStore(),
  crypto: VaultCrypto(params: KdfParams.testOnly),
);

/// Lets real async work (key derivation) finish, then rebuilds.
Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<SessionBloc> _pump(
  WidgetTester t, {
  VaultRepository? repo,
  Size size = const Size(1000, 900),
  Brightness brightness = Brightness.light,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final bloc = SessionBloc(repo ?? _repo())..add(const SessionEvent.started());
  addTearDown(bloc.close);
  await t.pumpWidget(
    SuApp(
      brightness: brightness,
      home: BlocProvider.value(
        value: bloc,
        child: const SessionGate(child: Center(child: Text('UNLOCKED'))),
      ),
    ),
  );
  await _settle(t);
  return bloc;
}

Future<void> _type(WidgetTester t, String key, String text) async {
  await t.enterText(
    find.descendant(
      of: find.byKey(Key(key)),
      matching: find.byType(EditableText),
    ),
    text,
  );
  await t.pump();
}

Future<void> _tap(WidgetTester t, String key) async {
  await t.ensureVisible(find.byKey(Key(key)));
  await t.tap(find.byKey(Key(key)));
  await t.pump();
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('the unlock field stays above the on-screen keyboard', (t) async {
    final repo = _repo();
    await t.runAsync(() async {
      await repo.create('correct horse battery staple');
      repo.lock();
    });
    t.view.viewInsets = const FakeViewPadding(bottom: 400);
    addTearDown(t.view.resetViewInsets);
    await _pump(t, repo: repo, size: const Size(390, 844));
    final field = t.getRect(find.byKey(const Key('unlock-password')));
    expect(field.bottom, lessThanOrEqualTo(844 - 400));
  });

  group('create vault', () {
    testWidgets('a fresh install shows the create screen, not the vault', (
      t,
    ) async {
      await _pump(t);
      expect(find.text('Create your vault'), findsOneWidget);
      expect(find.text('UNLOCKED'), findsNothing);
      expect(find.byKey(const Key('unlock-password')), findsNothing);
    });

    testWidgets('warns plainly that the password cannot be recovered', (
      t,
    ) async {
      await _pump(t);
      expect(find.textContaining('cannot be recovered'), findsWidgets);
    });

    testWidgets('submit stays disabled until the warning is acknowledged', (
      t,
    ) async {
      final bloc = await _pump(t);
      await _type(t, 'create-password', _pw);
      await _type(t, 'create-confirm', _pw);
      await _tap(t, 'create-submit');
      await _settle(t);
      expect(bloc.state.status, SessionStatus.noVault);
      expect(find.text('UNLOCKED'), findsNothing);
    });

    testWidgets('shows a live strength reading', (t) async {
      await _pump(t);
      expect(find.byKey(const Key('create-strength')), findsNothing);
      await _type(t, 'create-password', 'abc');
      expect(find.byKey(const Key('create-strength')), findsOneWidget);
      expect(find.textContaining('Very weak'), findsOneWidget);
      await _type(t, 'create-password', 'Tr0ub4dor&3-horse-staple-XQ');
      expect(find.textContaining('Excellent'), findsOneWidget);
    });

    testWidgets('too short: shows the minimum and does not create', (t) async {
      final bloc = await _pump(t);
      await _type(t, 'create-password', 'short');
      await _type(t, 'create-confirm', 'short');
      await _tap(t, 'create-ack');
      await _tap(t, 'create-submit');
      expect(find.textContaining('at least 12'), findsOneWidget);
      expect(bloc.state.busy, isFalse);
      expect(bloc.state.status, SessionStatus.noVault);
    });

    testWidgets('mismatched confirmation is flagged on the confirm field', (
      t,
    ) async {
      await _pump(t);
      await _type(t, 'create-password', _pw);
      await _type(t, 'create-confirm', '${_pw}x');
      await _tap(t, 'create-ack');
      await _tap(t, 'create-submit');
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('a valid form creates the vault and shows the app', (t) async {
      final store = InMemoryVaultStore();
      await _pump(t, repo: _repo(store));
      await _type(t, 'create-password', _pw);
      await _type(t, 'create-confirm', _pw);
      await _tap(t, 'create-ack');
      await _tap(t, 'create-submit');
      await _settle(t);
      expect(find.text('UNLOCKED'), findsOneWidget);
      expect(store.bytes, isNotNull);
    });

    testWidgets('shows progress and locks the form while working', (t) async {
      final store = _GatedStore();
      await _pump(t, repo: _repo(store));
      await _type(t, 'create-password', _pw);
      await _type(t, 'create-confirm', _pw);
      await _tap(t, 'create-ack');
      await _tap(t, 'create-submit');
      await _settle(t);
      expect(find.byType(SuSpinner), findsOneWidget);
      expect(find.textContaining('Creating'), findsOneWidget);
      final f = t.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('create-password')),
          matching: find.byType(EditableText),
        ),
      );
      expect(f.readOnly, isTrue);
      store.gate.complete();
      await _settle(t);
      expect(find.text('UNLOCKED'), findsOneWidget);
    });

    testWidgets('a storage failure is explained and the form stays usable', (
      t,
    ) async {
      final store = InMemoryVaultStore()..failNextWrite = true;
      await _pump(t, repo: _repo(store));
      await _type(t, 'create-password', _pw);
      await _type(t, 'create-confirm', _pw);
      await _tap(t, 'create-ack');
      await _tap(t, 'create-submit');
      await _settle(t);
      expect(find.textContaining('Could not save'), findsOneWidget);
      expect(find.text('UNLOCKED'), findsNothing);
      expect(find.byKey(const Key('create-password')), findsOneWidget);
    });

    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      for (final b in Brightness.values) {
        testWidgets(
          'lays out without overflow at ${size.width.toInt()} px, ${b.name}',
          (t) async {
            await _pump(t, size: size, brightness: b);
            await _type(t, 'create-password', _pw);
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  });

  group('unlock', () {
    Future<VaultRepository> existing() async {
      final r = _repo();
      await r.create(_pw);
      r.lock();
      return r;
    }

    testWidgets('an existing vault shows unlock, and hides the app', (t) async {
      await _pump(t, repo: await existing());
      expect(find.text('Unlock Kavach'), findsOneWidget);
      expect(find.text('UNLOCKED'), findsNothing);
      expect(find.byKey(const Key('create-password')), findsNothing);
    });

    testWidgets('the password is hidden by default', (t) async {
      await _pump(t, repo: await existing());
      final f = t.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('unlock-password')),
          matching: find.byType(EditableText),
        ),
      );
      expect(f.obscureText, isTrue);
    });

    testWidgets('the right password unlocks', (t) async {
      await _pump(t, repo: await existing());
      await _type(t, 'unlock-password', _pw);
      await _tap(t, 'unlock-submit');
      await _settle(t);
      expect(find.text('UNLOCKED'), findsOneWidget);
    });

    testWidgets('pressing Enter submits', (t) async {
      await _pump(t, repo: await existing());
      await _type(t, 'unlock-password', _pw);
      await t.testTextInput.receiveAction(TextInputAction.done);
      await _settle(t);
      expect(find.text('UNLOCKED'), findsOneWidget);
    });

    testWidgets('a wrong password shows an error, keeps the vault locked', (
      t,
    ) async {
      await _pump(t, repo: await existing());
      await _type(t, 'unlock-password', 'not the password');
      await _tap(t, 'unlock-submit');
      await _settle(t);
      expect(find.text('Wrong password'), findsOneWidget);
      expect(find.text('UNLOCKED'), findsNothing);
    });

    testWidgets('an empty password does not start key derivation', (t) async {
      final bloc = await _pump(t, repo: await existing());
      await _tap(t, 'unlock-submit');
      expect(bloc.state.busy, isFalse);
      expect(find.text('Enter your master password'), findsOneWidget);
    });

    testWidgets('failed attempts are counted for the user', (t) async {
      await _pump(t, repo: await existing());
      for (var i = 0; i < 2; i++) {
        await _type(t, 'unlock-password', 'nope nope nope');
        await _tap(t, 'unlock-submit');
        await _settle(t);
      }
      expect(find.textContaining('2 failed attempts'), findsOneWidget);
    });

    testWidgets('a damaged vault says so rather than blaming the password', (
      t,
    ) async {
      final store = InMemoryVaultStore();
      final r = _repo(store);
      await r.create(_pw);
      r.lock();
      store.bytes = store.bytes!.sublist(0, 20);
      await _pump(t, repo: r);
      await _type(t, 'unlock-password', _pw);
      await _tap(t, 'unlock-submit');
      await _settle(t);
      expect(find.textContaining('damaged'), findsOneWidget);
    });

    testWidgets('locking from the app returns to the unlock screen', (t) async {
      final bloc = await _pump(t, repo: await existing());
      await _type(t, 'unlock-password', _pw);
      await _tap(t, 'unlock-submit');
      await _settle(t);
      bloc.add(const SessionEvent.lockRequested());
      await _settle(t);
      expect(find.text('UNLOCKED'), findsNothing);
      expect(find.text('Unlock Kavach'), findsOneWidget);
      // The previous password is not left in the field.
      final f = t.widget<EditableText>(
        find.descendant(
          of: find.byKey(const Key('unlock-password')),
          matching: find.byType(EditableText),
        ),
      );
      expect(f.controller.text, isEmpty);
    });

    for (final size in const [Size(390, 844), Size(1280, 800)]) {
      for (final b in Brightness.values) {
        testWidgets(
          'lays out without overflow at ${size.width.toInt()} px, ${b.name}',
          (t) async {
            await _pump(t, repo: await existing(), size: size, brightness: b);
            await _type(t, 'unlock-password', 'x');
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  });

  testWidgets('a storage error on start offers Retry', (t) async {
    final store = _FailingStore();
    await _pump(t, repo: _repo(store));
    expect(find.textContaining('Could not read'), findsOneWidget);
    store.fail = false;
    await _tap(t, 'gate-retry');
    await _settle(t);
    expect(find.text('Create your vault'), findsOneWidget);
  });
}

class _GatedStore extends InMemoryVaultStore {
  final gate = Completer<void>();
  @override
  Future<void> write(Uint8List data) async {
    await gate.future;
    return super.write(data);
  }
}

class _FailingStore extends InMemoryVaultStore {
  bool fail = true;
  @override
  Future<bool> exists() async {
    if (fail) throw StateError('disk unavailable');
    return super.exists();
  }
}
