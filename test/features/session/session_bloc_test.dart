import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/session/bloc/session_bloc.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';

const _pw = 'correct horse battery staple';

class _ThrowingStore extends InMemoryVaultStore {
  bool failExists = false;
  @override
  Future<bool> exists() async {
    if (failExists) throw StateError('disk unavailable');
    return super.exists();
  }
}

(VaultRepository, _ThrowingStore) _make() {
  final store = _ThrowingStore();
  final repo = VaultRepository(
    store: store,
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  return (repo, store);
}

void main() {
  group('started', () {
    blocTest<SessionBloc, SessionState>(
      'goes to noVault when no vault file exists',
      build: () => SessionBloc(_make().$1),
      act: (b) => b.add(const SessionEvent.started()),
      expect: () => [const SessionState(status: SessionStatus.noVault)],
    );

    blocTest<SessionBloc, SessionState>(
      'goes to locked when a vault exists',
      build: () {
        final (repo, _) = _make();
        return SessionBloc(repo);
      },
      act: (b) async {
        await b.repository.create(_pw);
        b.repository.lock();
        b.add(const SessionEvent.started());
      },
      expect: () => [const SessionState(status: SessionStatus.locked)],
    );

    blocTest<SessionBloc, SessionState>(
      'reports an I/O failure instead of crashing',
      build: () {
        final (repo, store) = _make();
        store.failExists = true;
        return SessionBloc(repo);
      },
      act: (b) => b.add(const SessionEvent.started()),
      expect: () => [
        const SessionState(
          status: SessionStatus.checking,
          error: SessionError.ioFailure,
        ),
      ],
    );
  });

  group('create', () {
    blocTest<SessionBloc, SessionState>(
      'creates the vault and unlocks it',
      build: () => SessionBloc(_make().$1),
      seed: () => const SessionState(status: SessionStatus.noVault),
      act: (b) => b.add(const SessionEvent.createRequested(_pw)),
      expect: () => [
        const SessionState(status: SessionStatus.noVault, busy: true),
        const SessionState(status: SessionStatus.unlocked),
      ],
    );

    blocTest<SessionBloc, SessionState>(
      'refuses a weak password without touching storage',
      build: () => SessionBloc(_make().$1),
      seed: () => const SessionState(status: SessionStatus.noVault),
      act: (b) => b.add(const SessionEvent.createRequested('short')),
      expect: () => [
        const SessionState(
          status: SessionStatus.noVault,
          error: SessionError.weakPassword,
        ),
      ],
      verify: (b) => expect(b.repository.isUnlocked, isFalse),
    );

    blocTest<SessionBloc, SessionState>(
      'a write failure leaves no vault and reports an I/O error',
      build: () {
        final (repo, store) = _make();
        store.failNextWrite = true;
        return SessionBloc(repo);
      },
      seed: () => const SessionState(status: SessionStatus.noVault),
      act: (b) => b.add(const SessionEvent.createRequested(_pw)),
      expect: () => [
        const SessionState(status: SessionStatus.noVault, busy: true),
        const SessionState(
          status: SessionStatus.noVault,
          error: SessionError.ioFailure,
        ),
      ],
      verify: (b) => expect(b.repository.isUnlocked, isFalse),
    );

    blocTest<SessionBloc, SessionState>(
      'creating over an existing vault never overwrites it',
      build: () {
        final (repo, store) = _make();
        store.bytes = Uint8List.fromList([1, 2, 3]);
        return SessionBloc(repo);
      },
      seed: () => const SessionState(status: SessionStatus.noVault),
      act: (b) => b.add(const SessionEvent.createRequested(_pw)),
      expect: () => [
        const SessionState(status: SessionStatus.noVault, busy: true),
        const SessionState(
          status: SessionStatus.locked,
          error: SessionError.alreadyExists,
        ),
      ],
    );

    blocTest<SessionBloc, SessionState>(
      'ignores a second request while one is running',
      build: () => SessionBloc(_make().$1),
      seed: () => const SessionState(status: SessionStatus.noVault),
      act: (b) {
        b.add(const SessionEvent.createRequested(_pw));
        b.add(const SessionEvent.createRequested(_pw));
      },
      expect: () => [
        const SessionState(status: SessionStatus.noVault, busy: true),
        const SessionState(status: SessionStatus.unlocked),
      ],
    );
  });

  group('unlock', () {
    Future<SessionBloc> locked({SessionState? initial}) async {
      final (repo, _) = _make();
      await repo.create(_pw);
      repo.lock();
      return SessionBloc(
        repo,
        initial: initial ?? const SessionState(status: SessionStatus.locked),
      );
    }

    test('unlocks with the right password', () async {
      final b = await locked();
      b.add(const SessionEvent.unlockRequested(_pw));
      await expectLater(
        b.stream,
        emitsInOrder([
          const SessionState(status: SessionStatus.locked, busy: true),
          const SessionState(status: SessionStatus.unlocked),
        ]),
      );
      await b.close();
    });

    test('a wrong password reports an error and counts the attempt', () async {
      final b = await locked();
      b.add(const SessionEvent.unlockRequested('wrong wrong wrong'));
      await expectLater(
        b.stream,
        emitsInOrder([
          const SessionState(status: SessionStatus.locked, busy: true),
          const SessionState(
            status: SessionStatus.locked,
            error: SessionError.wrongPassword,
            failedAttempts: 1,
          ),
        ]),
      );
      b.add(const SessionEvent.unlockRequested('still wrong'));
      await expectLater(
        b.stream,
        emitsInOrder([
          isA<SessionState>().having((s) => s.busy, 'busy', true),
          isA<SessionState>().having((s) => s.failedAttempts, 'attempts', 2),
        ]),
      );
      await b.close();
    });

    test('a correct password after failures clears the error', () async {
      final b = await locked(
        initial: const SessionState(
          status: SessionStatus.locked,
          error: SessionError.wrongPassword,
          failedAttempts: 3,
        ),
      );
      b.add(const SessionEvent.unlockRequested(_pw));
      await expectLater(
        b.stream,
        emitsInOrder([
          isA<SessionState>().having((s) => s.busy, 'busy', true),
          const SessionState(status: SessionStatus.unlocked),
        ]),
      );
      await b.close();
    });

    test(
      'a damaged vault is reported as corrupt, not as a wrong password',
      () async {
        final (repo, store) = _make();
        await repo.create(_pw);
        repo.lock();
        store.bytes = Uint8List.fromList(List.filled(40, 7));
        final b = SessionBloc(
          repo,
          initial: const SessionState(status: SessionStatus.locked),
        );
        b.add(const SessionEvent.unlockRequested(_pw));
        await expectLater(
          b.stream,
          emitsInOrder([
            isA<SessionState>().having((s) => s.busy, 'busy', true),
            isA<SessionState>().having(
              (s) => s.error,
              'error',
              SessionError.corruptVault,
            ),
          ]),
        );
        await b.close();
      },
    );
  });

  group('lock', () {
    blocTest<SessionBloc, SessionState>(
      'locks an unlocked session and wipes the key',
      build: () => SessionBloc(_make().$1),
      seed: () => const SessionState(status: SessionStatus.noVault),
      act: (b) async {
        b.add(const SessionEvent.createRequested(_pw));
        await Future<void>.delayed(const Duration(milliseconds: 300));
        b.add(const SessionEvent.lockRequested());
      },
      wait: const Duration(milliseconds: 400),
      expect: () => [
        const SessionState(status: SessionStatus.noVault, busy: true),
        const SessionState(status: SessionStatus.unlocked),
        const SessionState(status: SessionStatus.locked),
      ],
      verify: (b) => expect(b.repository.isUnlocked, isFalse),
    );

    blocTest<SessionBloc, SessionState>(
      'lock while already locked does nothing',
      build: () => SessionBloc(_make().$1),
      seed: () => const SessionState(status: SessionStatus.locked),
      act: (b) => b.add(const SessionEvent.lockRequested()),
      expect: () => <SessionState>[],
    );
  });

  group('backup restore', () {
    Future<(SessionBloc, _ThrowingStore)> damaged() async {
      final (repo, store) = _make();
      await repo.create(_pw);
      await repo.upsertMany([]);
      repo.lock();
      store.bytes = Uint8List.fromList(List.filled(50, 3));
      return (
        SessionBloc(
          repo,
          initial: const SessionState(status: SessionStatus.locked),
        ),
        store,
      );
    }

    test('a corrupt main file with a backup offers the backup', () async {
      final (b, _) = await damaged();
      b.add(const SessionEvent.unlockRequested(_pw));
      await expectLater(
        b.stream,
        emitsThrough(
          isA<SessionState>()
              .having((s) => s.error, 'error', SessionError.corruptVault)
              .having((s) => s.backupAvailable, 'backup', true),
        ),
      );
      await b.close();
    });

    test('restoring from the backup unlocks', () async {
      final (b, _) = await damaged();
      b.add(const SessionEvent.restoreBackupRequested(_pw));
      await expectLater(
        b.stream,
        emitsThrough(const SessionState(status: SessionStatus.unlocked)),
      );
      await b.close();
    });

    test(
      'restoring with the wrong password counts as a failed attempt',
      () async {
        final (b, _) = await damaged();
        b.add(const SessionEvent.restoreBackupRequested('nope nope nope'));
        await expectLater(
          b.stream,
          emitsThrough(
            isA<SessionState>()
                .having((s) => s.error, 'error', SessionError.wrongPassword)
                .having((s) => s.failedAttempts, 'attempts', 1),
          ),
        );
        await b.close();
      },
    );
  });
}
