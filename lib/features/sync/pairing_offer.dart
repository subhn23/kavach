import 'dart:convert';
import 'dart:typed_data';

/// What a pairing QR code holds: where to connect, which device key to expect,
/// and a one-time secret. Seeing the code is what proves the other device is
/// in the room, so no 6-digit comparison is needed.
class PairingOffer {
  const PairingOffer({
    required this.hosts,
    required this.port,
    required this.publicKey,
    required this.secret,
  });

  static const prefix = 'kavach-pair:1:';

  /// How long a shown code stays valid.
  static const lifetime = Duration(minutes: 2);

  final List<String> hosts;
  final int port;
  final Uint8List publicKey;
  final Uint8List secret;

  String encode() =>
      '$prefix${base64Url.encode(utf8.encode(jsonEncode({'h': hosts, 'p': port, 'k': base64Encode(publicKey), 's': base64Encode(secret)})))}';

  /// Null for any QR code that is not a well-formed pairing code.
  static PairingOffer? decode(String text) {
    if (!text.startsWith(prefix) || text.length > 1024) return null;
    try {
      final m = jsonDecode(
        utf8.decode(base64Url.decode(text.substring(prefix.length))),
      ) as Map<String, dynamic>;
      final hosts = (m['h'] as List).cast<String>().take(4).toList();
      final port = m['p'] as int;
      final key = base64Decode(m['k'] as String);
      final secret = base64Decode(m['s'] as String);
      if (hosts.isEmpty || port < 1 || port > 65535) return null;
      if (key.length != 32 || secret.length != 16) return null;
      return PairingOffer(
        hosts: hosts,
        port: port,
        publicKey: key,
        secret: secret,
      );
    } catch (_) {
      return null;
    }
  }
}
