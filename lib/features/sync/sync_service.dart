import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import '../icons/site_icons.dart';
import '../vault/data/vault_repository.dart';
import 'channel.dart';
import 'discovery.dart';
import 'handshake.dart';
import 'identity.dart';
import 'pairing_offer.dart';
import 'sync_protocol.dart';
import 'trust_store.dart';

sealed class SyncEvent {
  const SyncEvent();
}

class SyncCompleted extends SyncEvent {
  const SyncCompleted(this.outcome);
  final SyncOutcome outcome;
}

class SyncFailed extends SyncEvent {
  const SyncFailed(this.message);
  final String message;
}

class NearbyChanged extends SyncEvent {
  const NearbyChanged(this.devices);
  final List<NearbyDevice> devices;
}

/// What the sync screen needs. [SyncService] is the real one.
abstract interface class SyncEngine {
  Stream<SyncEvent> get events;
  bool get running;
  int? get port;
  DeviceIdentity? get me;
  List<TrustedPeer> get peers;
  List<NearbyDevice> get nearby;

  /// Asked when an unknown device connects or is connected to.
  set confirmer(ConfirmPairing? c);

  Future<void> start();
  Future<void> stop();
  Future<SyncOutcome> syncWith(InternetAddress host, int port);

  /// A one-time pairing code to show as QR. Starts sync if it is off.
  Future<PairingOffer> createOffer();
  void cancelOffer();

  /// Connects to the device whose QR code was scanned, and syncs.
  Future<SyncOutcome> pairWith(PairingOffer offer);
  Future<void> revoke(String id);
  Future<void> rename(String name);
  Future<void> dispose();
}

/// Listens for other Kavach devices on the local network and syncs with
/// trusted ones. Runs only while the vault is unlocked and the user has turned
/// it on.
class SyncService implements SyncEngine {
  SyncService(
    this._repo, {
    required this.defaultName,
    this.tcpPort = 53320,
    this._discovery,
    DateTime Function()? clock,
    this.onChanged,
    Future<List<String>> Function()? addresses,
  }) : _addresses = addresses ?? localAddresses,
       _clock = clock ?? (() => DateTime.now().toUtc()),
       _trust = TrustStore(_repo);

  final VaultRepository _repo;
  final TrustStore _trust;
  final String defaultName;
  final int tcpPort;
  final UdpDiscovery? _discovery;
  final DateTime Function() _clock;

  /// Called after a sync changed the local vault (to refresh the UI).
  final void Function()? onChanged;

  /// Website icons to exchange, set while the vault is unlocked.
  IconShare? icons;

  final Future<List<String>> Function() _addresses;
  ({Uint8List secret, DateTime expires})? _offer;

  /// This device's IPv4 addresses on its networks.
  static Future<List<String>> localAddresses() async {
    final found = await NetworkInterface.list(type: InternetAddressType.IPv4);
    final all = [
      for (final i in found)
        for (final a in i.addresses)
          if (!a.isLoopback && !a.isLinkLocal) a.address,
    ];
    // Home and office networks first, VPN-style addresses after.
    all.sort((a, b) => (_isLan(b) ? 1 : 0) - (_isLan(a) ? 1 : 0));
    return all.take(4).toList();
  }

  static bool _isLan(String a) =>
      a.startsWith('192.168.') ||
      a.startsWith('10.') ||
      RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(a);

  Uint8List? _liveSecret() {
    final o = _offer;
    return o == null || _clock().isAfter(o.expires) ? null : o.secret;
  }

  @override
  Future<PairingOffer> createOffer() async {
    await start();
    final hosts = await _addresses();
    if (hosts.isEmpty) {
      throw const HandshakeFailed('Connect to a Wi-Fi network first.');
    }
    final r = Random.secure();
    final secret = Uint8List.fromList(List.generate(16, (_) => r.nextInt(256)));
    _offer = (secret: secret, expires: _clock().add(PairingOffer.lifetime));
    return PairingOffer(
      hosts: hosts,
      port: port!,
      publicKey: (await _identity()).publicKey,
      secret: secret,
    );
  }

  @override
  void cancelOffer() => _offer = null;

  final _events = StreamController<SyncEvent>.broadcast();
  ServerSocket? _server;
  StreamSubscription<List<NearbyDevice>>? _nearbySub;
  DeviceIdentity? _me;
  bool _busy = false;

  @override
  ConfirmPairing? confirmer;

  @override
  Stream<SyncEvent> get events => _events.stream;
  @override
  bool get running => _server != null;
  @override
  int? get port => _server?.port;
  @override
  DeviceIdentity? get me => _me;
  @override
  List<TrustedPeer> get peers => _repo.isUnlocked ? _trust.peers : const [];
  @override
  List<NearbyDevice> get nearby => _discovery?.devices ?? const [];

  Future<DeviceIdentity> _identity() async =>
      _me ??= await _trust.identity(defaultName: defaultName);

  Future<bool> _confirm(PeerInfo p, String code) async =>
      await confirmer?.call(p, code) ?? false;

  @override
  Future<void> start() async {
    if (running) return;
    final me = await _identity();
    ServerSocket server;
    try {
      server = await ServerSocket.bind(InternetAddress.anyIPv4, tcpPort);
    } on SocketException {
      server = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    }
    _server = server;
    server.listen(_accept, onError: (_) {});
    final d = _discovery;
    if (d != null) {
      try {
        await d.start(id: me.id, name: me.name, tcpPort: server.port);
        _nearbySub = d.changes.listen((l) => _events.add(NearbyChanged(l)));
      } on SocketException {
        // Discovery is a convenience; connecting by address still works.
      }
    }
  }

  Future<void> _accept(Socket socket) async {
    if (_busy) {
      socket.destroy();
      return;
    }
    _busy = true;
    try {
      final me = await _identity();
      final session = await Handshake.respond(
        SocketChannel(socket),
        me,
        trusted: [for (final p in _trust.peers) p.publicKey],
        confirm: _confirm,
        offeredSecret: _liveSecret,
        onSecretProven: cancelOffer,
      );
      await _afterHandshake(session);
    } catch (e) {
      _events.add(SyncFailed(_message(e)));
    } finally {
      _busy = false;
    }
  }

  Future<SyncOutcome> _afterHandshake(SecureSession session) async {
    try {
      final now = _clock();
      if (!session.peerWasTrusted) {
        await _trust.trust(
          TrustedPeer(
            id: session.peer.id,
            name: session.peer.name,
            publicKey: session.peer.publicKey,
            pairedAt: now,
          ),
        );
      }
      final outcome = await SyncProtocol.run(
        session,
        _repo,
        clock: _clock,
        icons: icons,
      );
      await _trust.markSynced(
        session.peer.id,
        at: now,
        name: session.peer.name,
      );
      if (outcome.changed) onChanged?.call();
      _events.add(SyncCompleted(outcome));
      return outcome;
    } finally {
      await session.close();
    }
  }

  @override
  Future<SyncOutcome> syncWith(InternetAddress host, int port) async {
    if (_busy) throw const HandshakeFailed('A sync is already running.');
    _busy = true;
    try {
      final me = await _identity();
      final ch = await SocketChannel.connect(host, port);
      final session = await Handshake.initiate(
        ch,
        me,
        trusted: [for (final p in _trust.peers) p.publicKey],
        confirm: _confirm,
      );
      return await _afterHandshake(session);
    } catch (e) {
      _events.add(SyncFailed(_message(e)));
      rethrow;
    } finally {
      _busy = false;
    }
  }

  @override
  Future<SyncOutcome> pairWith(PairingOffer offer) async {
    if (_busy) throw const HandshakeFailed('A sync is already running.');
    _busy = true;
    try {
      final me = await _identity();
      SocketChannel? ch;
      for (final h in offer.hosts) {
        final host = InternetAddress.tryParse(h);
        if (host == null) continue;
        try {
          ch = await SocketChannel.connect(host, offer.port);
          break;
        } on SocketException {
          // Try the next address.
        }
      }
      if (ch == null) throw const SocketException('unreachable');
      final session = await Handshake.initiate(
        ch,
        me,
        trusted: [for (final p in _trust.peers) p.publicKey],
        confirm: _confirm,
        pairingSecret: offer.secret,
        expectedPeer: offer.publicKey,
      );
      return await _afterHandshake(session);
    } catch (e) {
      _events.add(SyncFailed(_message(e)));
      rethrow;
    } finally {
      _busy = false;
    }
  }

  static String _message(Object e) => switch (e) {
    PairingRejected() => 'Pairing was declined.',
    HandshakeFailed(:final message) => message,
    ChannelTampered() => 'The connection was tampered with. Nothing was saved.',
    ChannelClosed() => 'The other device disconnected.',
    SocketException() =>
      'Could not reach the other device. Are both on the same network?',
    _ => 'Sync failed: $e',
  };

  @override
  Future<void> revoke(String id) => _trust.revoke(id);

  @override
  Future<void> rename(String name) async {
    _me = await _trust.rename(name);
    if (running) {
      await stop();
      await start();
    }
  }

  @override
  Future<void> stop() async {
    cancelOffer();
    await _nearbySub?.cancel();
    _nearbySub = null;
    await _discovery?.stop();
    await _server?.close();
    _server = null;
  }

  @override
  Future<void> dispose() async {
    await stop();
    await _discovery?.dispose();
    await _events.close();
  }
}
