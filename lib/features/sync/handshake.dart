import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import 'channel.dart';
import 'identity.dart';

class PeerInfo {
  const PeerInfo({
    required this.name,
    required this.publicKey,
    required this.id,
  });
  final String name;
  final Uint8List publicKey;
  final String id;
}

/// Shown to the user on both devices; they approve only if the codes match.
typedef ConfirmPairing = Future<bool> Function(PeerInfo peer, String code);

class HandshakeFailed implements Exception {
  const HandshakeFailed(this.message);
  final String message;
  @override
  String toString() => message;
}

class PairingRejected implements Exception {
  const PairingRejected();
  @override
  String toString() => 'Pairing was declined.';
}

/// Authenticated key exchange between two devices, each with a long-term
/// X25519 key ("s") and a fresh one per connection ("e"):
///
///   keys = HKDF(DH(e_i,e_r) | DH(e_i,s_r) | DH(s_i,e_r), salt = H(transcript))
///
/// Only the holders of both long-term private keys can derive the keys, and
/// the fresh keys give forward secrecy. A device not yet trusted must be
/// approved by the user after comparing a 6-digit code derived from the same
/// transcript on both screens: a man in the middle cannot make them match.
/// Each side then proves it derived the same keys by sending an encrypted
/// "ready" message (key confirmation).
abstract final class Handshake {
  static const _label = 'kavach-sync-v1';

  static Future<SecureSession> initiate(
    FrameChannel ch,
    DeviceIdentity me, {
    required List<Uint8List> trusted,
    required ConfirmPairing confirm,
    Duration timeout = const Duration(seconds: 15),
    Duration approvalTimeout = const Duration(minutes: 3),
    Uint8List? pairingSecret,
    Uint8List? expectedPeer,
  }) => _run(
    true,
    ch,
    me,
    trusted,
    confirm,
    timeout,
    approvalTimeout,
    null,
    pairingSecret,
    expectedPeer,
    null,
    null,
  );

  static Future<SecureSession> respond(
    FrameChannel ch,
    DeviceIdentity me, {
    required List<Uint8List> trusted,
    required ConfirmPairing confirm,
    Duration timeout = const Duration(seconds: 15),
    Duration approvalTimeout = const Duration(minutes: 3),
    @visibleForTesting Uint8List? spoofPublicKey,
    Uint8List? Function()? offeredSecret,
    void Function()? onSecretProven,
  }) => _run(
    false,
    ch,
    me,
    trusted,
    confirm,
    timeout,
    approvalTimeout,
    spoofPublicKey,
    null,
    null,
    offeredSecret,
    onSecretProven,
  );

  static Future<SecureSession> _run(
    bool initiator,
    FrameChannel ch,
    DeviceIdentity me,
    List<Uint8List> trusted,
    ConfirmPairing confirm,
    Duration timeout,
    Duration approvalTimeout,
    Uint8List? spoof,
    Uint8List? pairingSecret,
    Uint8List? expectedPeer,
    Uint8List? Function()? offeredSecret,
    void Function()? onSecretProven,
  ) async {
    final q = FrameQueue(ch.incoming);
    final x = X25519();
    final eph = await x.newKeyPair();
    final epub = Uint8List.fromList((await eph.extractPublicKey()).bytes);
    final spub = spoof ?? me.publicKey;

    ch.send(
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'kind': 'kavach-sync',
            'v': 1,
            'name': me.name,
            's': base64Encode(spub),
            'e': base64Encode(epub),
            if (pairingSecret != null) 'q': true,
          }),
        ),
      ),
    );

    final Uint8List peerS, peerE;
    final String peerName;
    var peerScanned = false;
    try {
      final raw = await q.next(timeout: timeout);
      final m = jsonDecode(utf8.decode(raw)) as Map<String, dynamic>;
      if (m['kind'] != 'kavach-sync') throw const FormatException();
      if (m['v'] != 1) {
        throw const HandshakeFailed(
          'The other device runs an incompatible Kavach version.',
        );
      }
      peerS = base64Decode(m['s'] as String);
      peerE = base64Decode(m['e'] as String);
      peerName = (m['name'] as String?)?.trim() ?? 'Unknown device';
      peerScanned = !initiator && m['q'] == true;
      if (peerS.length != 32 || peerE.length != 32) {
        throw const FormatException();
      }
    } on HandshakeFailed {
      await ch.close();
      rethrow;
    } on TimeoutException {
      await ch.close();
      throw const HandshakeFailed('The other device did not answer.');
    } on ChannelClosed {
      throw const HandshakeFailed('The other device disconnected.');
    } catch (_) {
      await ch.close();
      throw const HandshakeFailed('The other device is not speaking Kavach.');
    }

    if (expectedPeer != null && !sameBytes(expectedPeer, peerS)) {
      await ch.close();
      throw const HandshakeFailed(
        'This is not the device that showed the QR code.',
      );
    }
    final secret = peerScanned ? offeredSecret?.call() : pairingSecret;
    if (peerScanned && secret == null) {
      await ch.close();
      throw const HandshakeFailed('That QR code has expired. Show a new one.');
    }
    final viaQr = secret != null;

    Future<List<int>> dh(SimpleKeyPair mine, Uint8List theirs) async =>
        (await x.sharedSecretKey(
          keyPair: mine,
          remotePublicKey: SimplePublicKey(theirs, type: KeyPairType.x25519),
        )).extractBytes();

    final List<int> dh1, dh2, dh3;
    final Uint8List si, ei, sr, er;
    if (initiator) {
      dh1 = await dh(eph, peerE);
      dh2 = await dh(eph, peerS); // e_i, s_r
      dh3 = await dh(me.keyPair, peerE); // s_i, e_r
      (si, ei, sr, er) = (spub, epub, peerS, peerE);
    } else {
      dh1 = await dh(eph, peerE);
      dh2 = await dh(me.keyPair, peerE); // s_r, e_i
      dh3 = await dh(eph, peerS); // e_r, s_i
      (si, ei, sr, er) = (peerS, peerE, spub, epub);
    }

    final transcript = (await Sha256().hash([
      ...utf8.encode(_label),
      ...si,
      ...ei,
      ...sr,
      ...er,
    ])).bytes;
    Future<List<int>> hkdf(String info, int n) async =>
        (await Hkdf(hmac: Hmac.sha256(), outputLength: n).deriveKey(
          secretKey: SecretKey([...dh1, ...dh2, ...dh3, ...?secret]),
          nonce: transcript,
          info: utf8.encode(info),
        )).extractBytes();

    final keys = await hkdf('keys', 64);
    final sasBytes = await hkdf('sas', 4);
    final sasInt = ByteData.sublistView(Uint8List.fromList(sasBytes))
        .getUint32(0);
    final code = (sasInt % 1000000).toString().padLeft(6, '0');

    final i2r = SecretKey(keys.sublist(0, 32));
    final r2i = SecretKey(keys.sublist(32));
    final peer = PeerInfo(
      name: peerName,
      publicKey: peerS,
      id: await keyId(peerS),
    );
    final wasTrusted = trusted.any((t) => sameBytes(t, peerS));
    final session = SecureSession._(
      ch,
      q,
      sendKey: initiator ? i2r : r2i,
      recvKey: initiator ? r2i : i2r,
      peer: peer,
      peerWasTrusted: wasTrusted,
    );

    Future<bool> ask(String shown) async {
      try {
        return wasTrusted || await confirm(peer, shown);
      } catch (_) {
        return false;
      }
    }

    Future<void> answer(bool ok) => session.send(
      Uint8List.fromList(utf8.encode(jsonEncode({'ready': ok}))),
    );

    var approved = false;
    Future<bool> peerAnswer() async {
      try {
        final r = await session.receive(timeout: approvalTimeout);
        return (jsonDecode(utf8.decode(r)) as Map<String, dynamic>)['ready'] ==
            true;
      } on ChannelTampered {
        await ch.close();
        throw const HandshakeFailed(
          'The other device could not prove its identity.',
        );
      } on ChannelClosed {
        if (!viaQr && !approved) throw const PairingRejected();
        throw const HandshakeFailed('The other device disconnected.');
      } on TimeoutException {
        await ch.close();
        throw const HandshakeFailed('Timed out waiting for the other device.');
      } catch (_) {
        await ch.close();
        throw const HandshakeFailed('The other device sent an invalid answer.');
      }
    }

    final bool peerApproved;
    if (viaQr && !initiator) {
      // The scanner must first prove it read the code; only then ask.
      peerApproved = await peerAnswer();
      onSecretProven?.call();
      approved = peerApproved && await ask('');
      await answer(approved);
    } else {
      // Scanning the code is the scanner's approval.
      approved = viaQr || await ask(code);
      await answer(approved);
      peerApproved = await peerAnswer();
    }
    if (!approved || !peerApproved) {
      await ch.close();
      throw const PairingRejected();
    }
    return session;
  }
}

/// Encrypted, authenticated, ordered messages over a [FrameChannel].
/// XChaCha20-Poly1305 with a separate key per direction and a counter nonce,
/// so altered, reordered or replayed frames are rejected.
class SecureSession {
  SecureSession._(
    this._ch,
    this._q, {
    required this._sendKey,
    required this._recvKey,
    required this.peer,
    required this.peerWasTrusted,
  });

  final FrameChannel _ch;
  final FrameQueue _q;
  final SecretKey _sendKey;
  final SecretKey _recvKey;
  final PeerInfo peer;

  /// True if the peer's key was already trusted (no code was shown).
  final bool peerWasTrusted;

  static final _aead = Xchacha20.poly1305Aead();
  int _sendCounter = 0;
  int _recvCounter = 0;
  Future<void> _chain = Future.value();

  static List<int> _nonce(int n) {
    final b = ByteData(24)..setUint64(16, n);
    return b.buffer.asUint8List();
  }

  /// Messages are sent in call order.
  Future<void> send(Uint8List data) {
    final n = _sendCounter++;
    return _chain = _chain.then((_) async {
      final box = await _aead.encrypt(
        data,
        secretKey: _sendKey,
        nonce: _nonce(n),
      );
      _ch.send(Uint8List.fromList(box.concatenation(nonce: false)));
    });
  }

  Future<Uint8List> receive({Duration? timeout}) async {
    final frame = await _q.next(timeout: timeout);
    final n = _recvCounter++;
    if (frame.length < 16) throw const ChannelTampered();
    try {
      final clear = await _aead.decrypt(
        SecretBox(
          frame.sublist(0, frame.length - 16),
          nonce: _nonce(n),
          mac: Mac(frame.sublist(frame.length - 16)),
        ),
        secretKey: _recvKey,
      );
      return Uint8List.fromList(clear);
    } on SecretBoxAuthenticationError {
      await _ch.close();
      throw const ChannelTampered();
    }
  }

  Future<void> close() async {
    await _chain.catchError((_) {});
    await _ch.close();
  }
}
