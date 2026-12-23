import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/sync/handshake.dart';
import 'package:kavach/features/sync/pairing_offer.dart';
import 'package:kavach/features/sync/sync_service.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

Future<VaultRepository> repo(String title) async {
  final r = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await r.create('correct horse battery staple');
  await r.upsertMany([
    VaultEntry(id: title, title: title, updatedAt: DateTime.utc(2026)),
  ]);
  return r;
}

void main() {
  late VaultRepository ra, rb;
  late SyncService shower, scanner;
  late DateTime now;
  final prompts = <String>[];
  var approve = true;

  setUp(() async {
    prompts.clear();
    approve = true;
    now = DateTime.utc(2026, 6, 1);
    ra = await repo('Mac');
    rb = await repo('Phone');
    shower =
        SyncService(
            ra,
            defaultName: 'Laptop',
            tcpPort: 0,
            clock: () => now,
            addresses: () async => ['127.0.0.1'],
          )
          ..confirmer = (p, code) async {
            prompts.add('${p.name}|$code');
            return approve;
          };
    scanner = SyncService(rb, defaultName: 'Mobile', tcpPort: 0)
      ..confirmer = (p, code) async => fail('the scanner is never asked');
  });

  tearDown(() async {
    await shower.dispose();
    await scanner.dispose();
  });

  PairingOffer reparse(PairingOffer o) => PairingOffer.decode(o.encode())!;

  test('payload round-trips and junk is rejected', () async {
    final o = await shower.createOffer();
    final d = reparse(o);
    expect(d.hosts, ['127.0.0.1']);
    expect(d.port, shower.port);
    expect(d.publicKey, shower.me!.publicKey);
    expect(d.secret, hasLength(16));
    expect(PairingOffer.decode('otpauth://totp/x?secret=AAAA'), isNull);
    expect(PairingOffer.decode('kavach-pair:1:%%%'), isNull);
  });

  test('scanning pairs with one approval, no code, and merges', () async {
    final o = reparse(await shower.createOffer());
    await scanner.pairWith(o);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(prompts, ['Mobile|']);
    expect(ra.entries, hasLength(2));
    expect(rb.entries, hasLength(2));
    expect(shower.peers.single.name, 'Mobile');
    expect(scanner.peers.single.name, 'Laptop');
  });

  test('a code works once', () async {
    final o = await shower.createOffer();
    await scanner.pairWith(o);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await scanner.revoke(scanner.peers.single.id);
    await expectLater(scanner.pairWith(o), throwsA(isA<HandshakeFailed>()));
  });

  Future<void> refused(PairingOffer o) async {
    await expectLater(scanner.pairWith(o), throwsA(anything));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(prompts, isEmpty);
    expect(ra.entries, hasLength(1));
    expect(rb.entries, hasLength(1));
  }

  test('a wrong secret gets nothing and never prompts', () async {
    final o = await shower.createOffer();
    await refused(
      PairingOffer(
        hosts: o.hosts,
        port: o.port,
        publicKey: o.publicKey,
        secret: Uint8List(16),
      ),
    );
  });

  test('an expired or hidden code is refused', () async {
    final o = await shower.createOffer();
    now = now.add(const Duration(minutes: 3));
    await refused(o);
    final o2 = await shower.createOffer();
    shower.cancelOffer();
    await refused(o2);
  });

  test('a different device at that address is refused', () async {
    final o = await shower.createOffer();
    await refused(
      PairingOffer(
        hosts: o.hosts,
        port: o.port,
        publicKey: Uint8List(32)..[0] = 9,
        secret: o.secret,
      ),
    );
  });

  test('declining on the showing device shares nothing', () async {
    approve = false;
    final o = await shower.createOffer();
    await expectLater(scanner.pairWith(o), throwsA(isA<PairingRejected>()));
    expect(rb.entries, hasLength(1));
    expect(shower.peers, isEmpty);
  });

  test('unreachable addresses are skipped', () async {
    final o = await shower.createOffer();
    await scanner.pairWith(
      PairingOffer(
        hosts: ['not-an-address', ...o.hosts],
        port: o.port,
        publicKey: o.publicKey,
        secret: o.secret,
      ),
    );
    expect(rb.entries, hasLength(2));
  });
}
