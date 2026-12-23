import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class NearbyDevice {
  const NearbyDevice({
    required this.id,
    required this.name,
    required this.address,
    required this.port,
    required this.lastSeen,
  });
  final String id;
  final String name;
  final InternetAddress address;
  final int port;
  final DateTime lastSeen;
}

/// LAN discovery by UDP broadcast, like LocalSend. The announcement carries
/// only a device name, a key id and a TCP port: nothing from the vault. It is
/// not trusted for anything; pairing and the encrypted channel are.
class UdpDiscovery {
  UdpDiscovery({
    this.port = defaultPort,
    List<InternetAddress>? targets,
    this.interval = const Duration(seconds: 3),
    this.ttl = const Duration(seconds: 12),
    DateTime Function()? clock,
  }) : targets = targets ?? [InternetAddress('255.255.255.255')],
       _clock = clock ?? DateTime.now;

  static const defaultPort = 53321;
  final int port;
  final List<InternetAddress> targets;
  final Duration interval;
  final Duration ttl;
  final DateTime Function() _clock;

  RawDatagramSocket? _socket;
  Timer? _timer;
  final _seen = <String, NearbyDevice>{};
  final _changes = StreamController<List<NearbyDevice>>.broadcast();

  Stream<List<NearbyDevice>> get changes => _changes.stream;
  List<NearbyDevice> get devices {
    final cutoff = _clock().subtract(ttl);
    return _seen.values.where((d) => d.lastSeen.isAfter(cutoff)).toList()
      ..sort((a, b) => a.name.compareTo(b.name));
  }

  static Uint8List encode({
    required String id,
    required String name,
    required int tcpPort,
  }) => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'kind': 'kavach',
        'v': 1,
        'id': id,
        'name': name,
        'port': tcpPort,
      }),
    ),
  );

  /// Null for anything that is not a well-formed announcement.
  static ({String id, String name, int port})? decode(Uint8List data) {
    if (data.length > 1024) return null;
    try {
      final m = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
      if (m['kind'] != 'kavach' || m['v'] != 1) return null;
      final id = m['id'] as String;
      final name = (m['name'] as String).trim();
      final port = m['port'] as int;
      if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(id)) return null;
      if (port <= 0 || port > 65535 || name.isEmpty) return null;
      return (
        id: id,
        name: name.length > 64 ? name.substring(0, 64) : name,
        port: port,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> start({
    required String id,
    required String name,
    required int tcpPort,
  }) async {
    await stop();
    final s = await RawDatagramSocket.bind(
      InternetAddress.anyIPv4,
      port,
      reuseAddress: true,
    );
    s.broadcastEnabled = true;
    _socket = s;
    s.listen((ev) {
      if (ev != RawSocketEvent.read) return;
      final d = s.receive();
      if (d == null) return;
      final a = decode(d.data);
      if (a == null || a.id == id) return;
      _seen[a.id] = NearbyDevice(
        id: a.id,
        name: a.name,
        address: d.address,
        port: a.port,
        lastSeen: _clock(),
      );
      _changes.add(devices);
    });
    final packet = encode(id: id, name: name, tcpPort: tcpPort);
    void announce() {
      for (final t in targets) {
        try {
          s.send(packet, t, port);
        } catch (_) {}
      }
    }

    announce();
    _timer = Timer.periodic(interval, (_) {
      announce();
      _changes.add(devices);
    });
  }

  Future<void> stop() async {
    _timer?.cancel();
    _timer = null;
    _socket?.close();
    _socket = null;
    _seen.clear();
  }

  Future<void> dispose() async {
    await stop();
    await _changes.close();
  }
}
