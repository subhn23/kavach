import 'dart:convert';
import 'dart:typed_data';

import '../vault/data/vault_repository.dart';
import 'identity.dart';

class TrustedPeer {
  const TrustedPeer({
    required this.id,
    required this.name,
    required this.publicKey,
    required this.pairedAt,
    this.lastSync,
  });

  final String id;
  final String name;
  final Uint8List publicKey;
  final DateTime pairedAt;
  final DateTime? lastSync;

  TrustedPeer copyWith({String? name, DateTime? lastSync}) => TrustedPeer(
    id: id,
    name: name ?? this.name,
    publicKey: publicKey,
    pairedAt: pairedAt,
    lastSync: lastSync ?? this.lastSync,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'key': base64Encode(publicKey),
    'pairedAt': pairedAt.toUtc().toIso8601String(),
    if (lastSync != null) 'lastSync': lastSync!.toUtc().toIso8601String(),
  };

  static TrustedPeer fromJson(Map<String, dynamic> j) => TrustedPeer(
    id: j['id'] as String,
    name: j['name'] as String,
    publicKey: base64Decode(j['key'] as String),
    pairedAt: DateTime.parse(j['pairedAt'] as String),
    lastSync: j['lastSync'] == null
        ? null
        : DateTime.parse(j['lastSync'] as String),
  );
}

/// Device identity and trusted devices, stored inside the encrypted vault, so
/// they are protected by the master password and travel with backups.
class TrustStore {
  TrustStore(this._repo);
  final VaultRepository _repo;
  static const _key = 'sync';
  DeviceIdentity? _identity;

  Map<String, dynamic> get _data =>
      Map<String, dynamic>.from((_repo.meta[_key] as Map?) ?? const {});

  Future<void> _save(Map<String, dynamic> d) => _repo.setMeta(_key, d);

  Future<DeviceIdentity> identity({required String defaultName}) async {
    if (_identity != null) return _identity!;
    final d = _data;
    final j = d['identity'] as Map?;
    if (j != null) {
      return _identity = await DeviceIdentity.fromJson(
        Map<String, dynamic>.from(j),
      );
    }
    final id = await DeviceIdentity.generate(defaultName);
    d['identity'] = await id.toJson();
    await _save(d);
    return _identity = id;
  }

  Future<DeviceIdentity> rename(String name) async {
    final current = await identity(defaultName: name);
    final next = current.renamed(name);
    final d = _data..['identity'] = await next.toJson();
    await _save(d);
    return _identity = next;
  }

  List<TrustedPeer> get peers => [
    for (final p in (_data['peers'] as List?) ?? const [])
      TrustedPeer.fromJson(Map<String, dynamic>.from(p as Map)),
  ];

  Future<void> _setPeers(List<TrustedPeer> list) async {
    final d = _data..['peers'] = [for (final p in list) p.toJson()];
    await _save(d);
  }

  Future<void> trust(TrustedPeer p) async {
    final list = peers.where((x) => x.id != p.id).toList()..add(p);
    await _setPeers(list);
  }

  Future<void> markSynced(String id, {required DateTime at, String? name}) =>
      _setPeers([
        for (final p in peers)
          p.id == id ? p.copyWith(lastSync: at, name: name) : p,
      ]);

  /// Revokes a device. It must be paired again (with a new code) to sync.
  Future<void> revoke(String id) =>
      _setPeers(peers.where((p) => p.id != id).toList());
}
