import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/sync/discovery.dart';
import 'package:kavach/features/sync/handshake.dart';
import 'package:kavach/features/sync/sync_service.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

Future<VaultRepository> repo(List<VaultEntry> entries) async {
  final r = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await r.create('correct horse battery staple');
  await r.upsertMany(entries);
  return r;
}

VaultEntry e(String id, String title, int day) => VaultEntry(
  id: id,
  title: title,
  password: 'pw-$id',
  updatedAt: DateTime.utc(2026, 1, day),
);

final loop = InternetAddress.loopbackIPv4;

void main() {
  late VaultRepository ra, rb;
  late SyncService a, b;
  var aApproves = true, bApproves = true;
  final codes = <String>[];
  var bChanged = 0;

  setUp(() async {
    codes.clear();
    aApproves = bApproves = true;
    bChanged = 0;
    ra = await repo([e('1', 'GitHub', 1), e('2', 'AWS', 1)]);
    rb = await repo([e('3', 'Bank', 2)]);
    a = SyncService(ra, defaultName: 'Laptop', tcpPort: 0)
      ..confirmer = (p, c) async {
        codes.add(c);
        return aApproves;
      };
    b =
        SyncService(
            rb,
            defaultName: 'Phone',
            tcpPort: 0,
            onChanged: () => bChanged++,
          )
          ..confirmer = (p, c) async {
            codes.add(c);
            return bApproves;
          };
    await b.start();
  });

  tearDown(() async {
    await a.dispose();
    await b.dispose();
  });

  test(
    'first sync pairs with a matching code, merges both ways and trusts',
    () async {
      final out = await a.syncWith(loop, b.port!);
      expect(codes, hasLength(2));
      expect(codes[0], codes[1]);
      expect(out.peerName, 'Phone');
      expect(
        ra.entries.map((x) => x.title),
        unorderedEquals(['GitHub', 'AWS', 'Bank']),
      );
      // Give B a moment to finish its side.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(
        rb.entries.map((x) => x.title),
        unorderedEquals(['GitHub', 'AWS', 'Bank']),
      );
      expect(bChanged, 1);
      expect(a.peers.single.name, 'Phone');
      expect(b.peers.single.name, 'Laptop');
      expect(a.peers.single.lastSync, isNotNull);
    },
  );

  test('later syncs do not ask again and carry edits and deletes', () async {
    await a.syncWith(loop, b.port!);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    codes.clear();
    await ra.delete('2', at: DateTime.now().toUtc());
    await rb.upsert(e('3', 'Bank (joint)', 5));
    await a.syncWith(loop, b.port!);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(codes, isEmpty);
    for (final r in [ra, rb]) {
      expect(
        r.entries.map((x) => x.title),
        unorderedEquals(['GitHub', 'Bank (joint)']),
      );
      expect(r.tombstones.containsKey('2'), isTrue);
    }
  });

  test('declining the code saves nothing and trusts nobody', () async {
    bApproves = false;
    await expectLater(
      a.syncWith(loop, b.port!),
      throwsA(isA<PairingRejected>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(ra.entries, hasLength(2));
    expect(rb.entries, hasLength(1));
    expect(a.peers, isEmpty);
    expect(b.peers, isEmpty);
  });

  test('a revoked device must be paired again', () async {
    await a.syncWith(loop, b.port!);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await b.revoke(b.peers.single.id);
    codes.clear();
    bApproves = false;
    await expectLater(
      a.syncWith(loop, b.port!),
      throwsA(isA<PairingRejected>()),
    );
    expect(codes, hasLength(1)); // only B asked; A still trusted B
  });

  test(
    'identity and trust live in the encrypted vault and survive a restart',
    () async {
      await a.syncWith(loop, b.port!);
      final id = a.me!.id;
      final a2 = SyncService(ra, defaultName: 'ignored', tcpPort: 0);
      await a2.start();
      expect(a2.me!.id, id);
      expect(a2.me!.name, 'Laptop');
      expect(a2.peers, hasLength(1));
      await a2.dispose();
    },
  );

  test('renaming the device is what peers see next time', () async {
    await a.rename('Work laptop');
    await a.syncWith(loop, b.port!);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(b.peers.single.name, 'Work laptop');
  });

  test('an unreachable address fails with a readable message', () async {
    final events = <SyncEvent>[];
    final sub = a.events.listen(events.add);
    final s = await ServerSocket.bind(loop, 0);
    final dead = s.port;
    await s.close();
    await expectLater(a.syncWith(loop, dead), throwsA(anything));
    await Future<void>.delayed(Duration.zero);
    expect((events.single as SyncFailed).message, contains('same network'));
    await sub.cancel();
  });

  test('a stranger speaking garbage does not disturb the listener', () async {
    final s = await Socket.connect(loop, b.port!);
    s.add([0, 0, 0, 5, 1, 2, 3, 4, 5]);
    await s.flush();
    await s.close();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await a.syncWith(loop, b.port!);
    expect(ra.entries, hasLength(3));
  });

  group('UdpDiscovery', () {
    test('announcements round-trip and junk is ignored', () {
      final p = UdpDiscovery.encode(id: 'a' * 32, name: 'Phone', tcpPort: 1234);
      expect(UdpDiscovery.decode(p), (id: 'a' * 32, name: 'Phone', port: 1234));
      expect(UdpDiscovery.decode(Uint8List.fromList([1, 2, 3])), isNull);
      expect(
        UdpDiscovery.decode(
          UdpDiscovery.encode(id: 'nothex', name: 'x', tcpPort: 1),
        ),
        isNull,
      );
      expect(
        UdpDiscovery.decode(
          UdpDiscovery.encode(id: 'a' * 32, name: 'x', tcpPort: 0),
        ),
        isNull,
      );
    });

    test('two devices see each other on loopback', () async {
      final probe = await RawDatagramSocket.bind(loop, 0);
      final pa = probe.port;
      probe.close();
      final probe2 = await RawDatagramSocket.bind(loop, 0);
      final pb = probe2.port;
      probe2.close();
      // Each listens on its own port and announces to the other's.
      final da = _Directed(listen: pa, target: pb);
      final db = _Directed(listen: pb, target: pa);
      await da.start(id: 'a' * 32, name: 'A', tcpPort: 1000);
      await db.start(id: 'b' * 32, name: 'B', tcpPort: 2000);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      expect(da.devices.single.name, 'B');
      expect(db.devices.single.port, 1000);
      await da.dispose();
      await db.dispose();
    });
  });
}

/// Discovery that listens on one port and announces to another, so two
/// instances can run on one machine.
class _Directed {
  _Directed({required int listen, required this._target})
    : _in = UdpDiscovery(port: listen, targets: const []);
  final UdpDiscovery _in;
  final int _target;
  RawDatagramSocket? _out;
  Timer? _t;

  List<NearbyDevice> get devices => _in.devices;

  Future<void> start({
    required String id,
    required String name,
    required int tcpPort,
  }) async {
    await _in.start(id: id, name: name, tcpPort: tcpPort);
    final o = _out = await RawDatagramSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
    );
    final pkt = UdpDiscovery.encode(id: id, name: name, tcpPort: tcpPort);
    void send() => o.send(pkt, InternetAddress.loopbackIPv4, _target);
    send();
    _t = Timer.periodic(const Duration(milliseconds: 100), (_) => send());
  }

  Future<void> dispose() async {
    _t?.cancel();
    _out?.close();
    await _in.dispose();
  }
}
