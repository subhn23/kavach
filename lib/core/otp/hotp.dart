import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';

import 'base32.dart';
import 'totp.dart';

/// RFC 4226 counter-based one-time password.
class Hotp extends Equatable {
  Hotp({
    required this.secret,
    this.issuer = '',
    this.account = '',
    this.digits = 6,
    this.counter = 0,
    this.algorithm = TotpAlgorithm.sha1,
  }) {
    if (digits < 6 || digits > 8) {
      throw ArgumentError.value(digits, 'digits', 'must be 6..8');
    }
    _key = Base32.decode(secret);
    if (_key.isEmpty) {
      throw ArgumentError.value(secret, 'secret', 'must not be empty');
    }
  }

  factory Hotp.fromUri(String uri) {
    final u = Uri.tryParse(uri);
    if (u == null || u.scheme != 'otpauth' || u.host != 'hotp') {
      throw FormatException('Not an otpauth://hotp URI', uri);
    }
    final secret = u.queryParameters['secret'];
    final counter = int.tryParse(u.queryParameters['counter'] ?? '');
    if (secret == null || secret.isEmpty) {
      throw FormatException('Missing secret', uri);
    }
    if (counter == null) throw FormatException('Missing counter', uri);
    final label = Uri.decodeComponent(u.path.replaceFirst('/', ''));
    var issuer = u.queryParameters['issuer'] ?? '';
    var account = label;
    final colon = label.indexOf(':');
    if (colon >= 0) {
      if (issuer.isEmpty) issuer = label.substring(0, colon);
      account = label.substring(colon + 1).trim();
    }
    return Hotp(
      secret: secret,
      issuer: issuer,
      account: account,
      counter: counter,
      digits: int.tryParse(u.queryParameters['digits'] ?? '') ?? 6,
      algorithm: TotpAlgorithm.parse(u.queryParameters['algorithm']),
    );
  }

  final String secret;
  final String issuer;
  final String account;
  final int digits;
  final int counter;
  final TotpAlgorithm algorithm;
  late final List<int> _key;

  String generate(int c) {
    final msg = List<int>.filled(8, 0);
    var v = c;
    for (var i = 7; i >= 0; i--) {
      msg[i] = v & 0xff;
      v >>= 8;
    }
    final mac = Hmac(algorithm.hash, _key).convert(msg).bytes;
    final o = mac.last & 0x0f;
    final bin =
        ((mac[o] & 0x7f) << 24) |
        (mac[o + 1] << 16) |
        (mac[o + 2] << 8) |
        mac[o + 3];
    var mod = 1;
    for (var i = 0; i < digits; i++) {
      mod *= 10;
    }
    return (bin % mod).toString().padLeft(digits, '0');
  }

  /// The same account with the counter advanced by one.
  Hotp next() => Hotp(
    secret: secret,
    issuer: issuer,
    account: account,
    digits: digits,
    counter: counter + 1,
    algorithm: algorithm,
  );

  String toUri() {
    final label = issuer.isEmpty
        ? Uri.encodeComponent(account)
        : '${Uri.encodeComponent(issuer)}:${Uri.encodeComponent(account)}';
    return Uri(
      scheme: 'otpauth',
      host: 'hotp',
      path: '/$label',
      queryParameters: {
        'secret': secret,
        if (issuer.isNotEmpty) 'issuer': issuer,
        'algorithm': algorithm.label,
        'digits': '$digits',
        'counter': '$counter',
      },
    ).toString().replaceFirst('%253A', ':').replaceFirst('%3A', ':');
  }

  @override
  List<Object?> get props => [
    secret,
    issuer,
    account,
    digits,
    counter,
    algorithm,
  ];
}
