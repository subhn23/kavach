import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/sync/channel.dart';
import 'package:kavach/features/sync/handshake.dart';
import 'package:kavach/features/sync/identity.dart';

Uint8List b(String s) => Uint8List.fromList(utf8.encode(s));
String s(Uint8List b) => utf8.decode(b);

class Peers {
  Peers(this.alice, this.bob);
  final DeviceIdentity alice;
  final DeviceIdentity bob;
}

Future<Peers> peers() async => Peers(
  await DeviceIdentity.generate('Alice laptop'),
  await DeviceIdentity.generate('Bob phone'),
);

Future<(SecureSession, SecureSession)> connect(
  Peers p, {
  bool aliceApproves = true,
  bool bobApproves = true,
  List<Uint8List> aliceTrusts = const [],
  List<Uint8List> bobTrusts = const [],
  void Function(String sas)? onAliceSas,
  void Function(String sas)? onBobSas,
}) {
  final (ca, cb) = MemoryChannel.pair();
  final a = Handshake.initiate(
    ca,
    p.alice,
    trusted: aliceTrusts,
    confirm: (peer, sas) async {
      onAliceSas?.call(sas);
      return aliceApproves;
    },
  );
  final r = Handshake.respond(
    cb,
    p.bob,
    trusted: bobTrusts,
    confirm: (peer, sas) async {
      onBobSas?.call(sas);
      return bobApproves;
    },
  );
  return (a, r).wait;
}

void main() {
  group('DeviceIdentity', () {
    test('has a stable id derived from its public key', () async {
      final a = await DeviceIdentity.generate('A');
      expect(a.id, hasLength(32));
      final back = await DeviceIdentity.fromJson(await a.toJson());
      expect(back.id, a.id);
      expect(back.name, 'A');
      expect(back.publicKey, a.publicKey);
    });

    test('two identities differ', () async {
      expect(
        (await DeviceIdentity.generate('x')).id,
        isNot((await DeviceIdentity.generate('x')).id),
      );
    });
  });

  group('pairing', () {
    test(
      'both sides see the same 6-digit code and can talk afterwards',
      () async {
        final p = await peers();
        String? sa, sb;
        final (a, bb) = await connect(
          p,
          onAliceSas: (x) => sa = x,
          onBobSas: (x) => sb = x,
        );
        expect(sa, matches(RegExp(r'^\d{6}$')));
        expect(sa, sb);
        expect(a.peer.publicKey, p.bob.publicKey);
        expect(a.peer.name, 'Bob phone');
        expect(bb.peer.publicKey, p.alice.publicKey);

        await a.send(b('hello bob'));
        expect(s(await bb.receive()), 'hello bob');
        await bb.send(b('hello alice'));
        expect(s(await a.receive()), 'hello alice');
      },
    );

    test('the code is different for every pairing', () async {
      final codes = <String>{};
      for (var i = 0; i < 4; i++) {
        final p = await peers();
        await connect(p, onAliceSas: codes.add);
      }
      expect(codes.length, greaterThan(1));
    });

    test('already trusted devices connect without asking', () async {
      final p = await peers();
      var asked = 0;
      final (a, _) = await connect(
        p,
        aliceTrusts: [p.bob.publicKey],
        bobTrusts: [p.alice.publicKey],
        onAliceSas: (_) => asked++,
        onBobSas: (_) => asked++,
      );
      expect(asked, 0);
      expect(a.peerWasTrusted, isTrue);
    });

    test('one side trusting is not enough: the other still asks', () async {
      final p = await peers();
      var asked = 0;
      await connect(
        p,
        aliceTrusts: [p.bob.publicKey],
        onAliceSas: (_) => asked++,
        onBobSas: (_) => asked++,
      );
      expect(asked, 1);
    });

    test('if either side declines, both fail', () async {
      final p = await peers();
      final (ca, cb) = MemoryChannel.pair();
      final a = Handshake.initiate(
        ca,
        p.alice,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final r = Handshake.respond(
        cb,
        p.bob,
        trusted: const [],
        confirm: (_, _) async => false,
      );
      await expectLater(a, throwsA(isA<PairingRejected>()));
      await expectLater(r, throwsA(isA<PairingRejected>()));
    });

    test('a man in the middle makes the two codes differ', () async {
      final p = await peers();
      final mallory = await DeviceIdentity.generate('Mallory');
      // alice <-> M1 ... M2 <-> bob, Mallory relays decrypted traffic.
      final (aliceEnd, m1) = MemoryChannel.pair();
      final (m2, bobEnd) = MemoryChannel.pair();
      String? sa, sb;
      final a = Handshake.initiate(
        aliceEnd,
        p.alice,
        trusted: const [],
        confirm: (_, sas) async {
          sa = sas;
          return true;
        },
      );
      final mA = Handshake.respond(
        m1,
        mallory,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final mB = Handshake.initiate(
        m2,
        mallory,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final bob = Handshake.respond(
        bobEnd,
        p.bob,
        trusted: const [],
        confirm: (_, sas) async {
          sb = sas;
          return true;
        },
      );
      await Future.wait([a, mA, mB, bob]);
      expect(sa, isNot(sb));
    });

    test('claiming a trusted key without owning it fails', () async {
      final p = await peers();
      final mallory = await DeviceIdentity.generate('Mallory');
      final (ca, cb) = MemoryChannel.pair();
      final a = Handshake.initiate(
        ca,
        p.alice,
        trusted: [p.bob.publicKey],
        confirm: (_, _) async => true,
      );
      // Mallory answers but presents Bob's public key in her hello.
      final r = Handshake.respond(
        cb,
        mallory,
        trusted: const [],
        confirm: (_, _) async => true,
        spoofPublicKey: p.bob.publicKey,
      );
      final rDone = r.then((_) {}, onError: (_) {});
      await expectLater(a, throwsA(isA<HandshakeFailed>()));
      await rDone;
    });

    test('a peer that never answers times out', () async {
      final p = await peers();
      final (ca, _) = MemoryChannel.pair();
      await expectLater(
        Handshake.initiate(
          ca,
          p.alice,
          trusted: const [],
          confirm: (_, _) async => true,
          timeout: const Duration(milliseconds: 100),
        ),
        throwsA(isA<HandshakeFailed>()),
      );
    });

    test('garbage instead of a hello fails cleanly', () async {
      final p = await peers();
      final (ca, cb) = MemoryChannel.pair();
      final r = Handshake.respond(
        cb,
        p.bob,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      ca.send(b('not a hello'));
      await expectLater(r, throwsA(isA<HandshakeFailed>()));
    });
  });

  group('SecureSession', () {
    test('frames are encrypted on the wire', () async {
      final p = await peers();
      final (ca, cb) = MemoryChannel.pair();
      final wire = <Uint8List>[];
      final tap = TappedChannel(ca, wire);
      final a = Handshake.initiate(
        tap,
        p.alice,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final r = Handshake.respond(
        cb,
        p.bob,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final (sa, sb) = await (a, r).wait;
      await sa.send(b('super secret payload'));
      await sb.receive();
      expect(
        wire.any(
          (f) => utf8.decode(f, allowMalformed: true).contains('super secret'),
        ),
        isFalse,
      );
    });

    test('a tampered frame is rejected', () async {
      final p = await peers();
      final (ca, cb) = MemoryChannel.pair();
      final tamper = TamperingChannel(cb);
      final a = Handshake.initiate(
        ca,
        p.alice,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final r = Handshake.respond(
        tamper,
        p.bob,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final (sa, sb) = await (a, r).wait;
      tamper.flipNext = true;
      await sa.send(b('payload'));
      await expectLater(sb.receive(), throwsA(isA<ChannelTampered>()));
    });

    test('a replayed frame is rejected', () async {
      final p = await peers();
      final (ca, cb) = MemoryChannel.pair();
      final tamper = TamperingChannel(cb);
      final a = Handshake.initiate(
        ca,
        p.alice,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final r = Handshake.respond(
        tamper,
        p.bob,
        trusted: const [],
        confirm: (_, _) async => true,
      );
      final (sa, sb) = await (a, r).wait;
      tamper.duplicateNext = true;
      await sa.send(b('once'));
      expect(s(await sb.receive()), 'once');
      await expectLater(sb.receive(), throwsA(isA<ChannelTampered>()));
    });

    test('many messages in both directions keep their order', () async {
      final p = await peers();
      final (a, bb) = await connect(p);
      for (var i = 0; i < 20; i++) {
        await a.send(b('a$i'));
        await bb.send(b('b$i'));
      }
      for (var i = 0; i < 20; i++) {
        expect(s(await bb.receive()), 'a$i');
        expect(s(await a.receive()), 'b$i');
      }
    });

    test('a big payload round-trips', () async {
      final p = await peers();
      final (a, bb) = await connect(p);
      final big = Uint8List.fromList(
        List.generate(2 * 1024 * 1024, (i) => i % 251),
      );
      await a.send(big);
      expect(await bb.receive(), big);
    });

    test('receive fails when the peer disconnects', () async {
      final p = await peers();
      final (a, bb) = await connect(p);
      await a.close();
      await expectLater(bb.receive(), throwsA(isA<ChannelClosed>()));
    });
  });
}

class TappedChannel implements FrameChannel {
  TappedChannel(this._inner, this.log);
  final FrameChannel _inner;
  final List<Uint8List> log;
  @override
  Stream<Uint8List> get incoming => _inner.incoming.map((f) {
    log.add(f);
    return f;
  });
  @override
  void send(Uint8List data) {
    log.add(data);
    _inner.send(data);
  }

  @override
  Future<void> close() => _inner.close();
}

/// Alters frames this side receives.
class TamperingChannel implements FrameChannel {
  TamperingChannel(this._inner);
  final FrameChannel _inner;
  bool flipNext = false;
  bool duplicateNext = false;
  late final StreamController<Uint8List> _out = StreamController<Uint8List>()
    ..addStream(
      _inner.incoming.expand((f) {
        if (flipNext) {
          flipNext = false;
          final c = Uint8List.fromList(f);
          c[c.length - 1] ^= 1;
          return [c];
        }
        if (duplicateNext) {
          duplicateNext = false;
          return [f, f];
        }
        return [f];
      }),
    );
  @override
  Stream<Uint8List> get incoming => _out.stream;
  @override
  void send(Uint8List data) => _inner.send(data);
  @override
  Future<void> close() => _inner.close();
}
