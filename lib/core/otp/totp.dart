import 'package:crypto/crypto.dart';
import 'package:equatable/equatable.dart';

import 'base32.dart';

enum TotpAlgorithm {
  sha1('SHA1'),
  sha256('SHA256'),
  sha512('SHA512');

  const TotpAlgorithm(this.label);
  final String label;

  Hash get hash => switch (this) {
    sha1 => sha1Hash,
    sha256 => sha256Hash,
    sha512 => sha512Hash,
  };

  static TotpAlgorithm parse(String? v) => switch (v?.toUpperCase()) {
    null || 'SHA1' => TotpAlgorithm.sha1,
    'SHA256' => TotpAlgorithm.sha256,
    'SHA512' => TotpAlgorithm.sha512,
    _ => throw FormatException('Unsupported algorithm', v),
  };
}

// `sha1` etc. would clash with the enum members above.
final Hash sha1Hash = sha1;
final Hash sha256Hash = sha256;
final Hash sha512Hash = sha512;

/// How a code is shown: ordinary digits, or Steam Guard's five letters.
enum TotpEncoder { numeric, steam }

/// RFC 6238 time-based one-time password, compatible with Google Authenticator.
class Totp extends Equatable {
  Totp({
    required this.secret,
    this.issuer = '',
    this.account = '',
    this.digits = 6,
    this.period = 30,
    this.algorithm = TotpAlgorithm.sha1,
    this.encoder = TotpEncoder.numeric,
  }) {
    if (digits < 6 || digits > 8) {
      throw ArgumentError.value(digits, 'digits', 'must be 6..8');
    }
    if (period <= 0) {
      throw ArgumentError.value(period, 'period', 'must be positive');
    }
    _key = Base32.decode(secret);
    if (_key.isEmpty) {
      throw ArgumentError.value(secret, 'secret', 'must not be empty');
    }
  }

  /// Parses an `otpauth://totp/...` URI (as found in authenticator QR codes).
  factory Totp.fromUri(String uri) {
    final u = Uri.tryParse(uri);
    if (u == null || u.scheme != 'otpauth' || u.host != 'totp') {
      throw FormatException('Not an otpauth://totp URI', uri);
    }
    final secret = u.queryParameters['secret'];
    if (secret == null || secret.isEmpty) {
      throw FormatException('Missing secret', uri);
    }
    final label = Uri.decodeComponent(u.path.replaceFirst('/', ''));
    var issuer = u.queryParameters['issuer'] ?? '';
    var account = label;
    final colon = label.indexOf(':');
    if (colon >= 0) {
      if (issuer.isEmpty) issuer = label.substring(0, colon);
      account = label.substring(colon + 1).trim();
    }
    return Totp(
      secret: secret,
      issuer: issuer,
      account: account,
      algorithm: TotpAlgorithm.parse(u.queryParameters['algorithm']),
      digits: int.tryParse(u.queryParameters['digits'] ?? '') ?? 6,
      period: int.tryParse(u.queryParameters['period'] ?? '') ?? 30,
      encoder: u.queryParameters['encoder'] == 'steam'
          ? TotpEncoder.steam
          : TotpEncoder.numeric,
    );
  }

  final String secret;
  final String issuer;
  final String account;
  final int digits;
  final int period;
  final TotpAlgorithm algorithm;
  final TotpEncoder encoder;

  static const _steamAlphabet = '23456789BCDFGHJKMNPQRTVWXY';

  late final List<int> _key;

  String generate(DateTime time) {
    final counter = time.toUtc().millisecondsSinceEpoch ~/ 1000 ~/ period;
    final msg = List<int>.filled(8, 0);
    var c = counter;
    for (var i = 7; i >= 0; i--) {
      msg[i] = c & 0xff;
      c >>= 8;
    }
    final mac = Hmac(algorithm.hash, _key).convert(msg).bytes;
    final offset = mac.last & 0x0f;
    final bin =
        ((mac[offset] & 0x7f) << 24) |
        (mac[offset + 1] << 16) |
        (mac[offset + 2] << 8) |
        mac[offset + 3];
    if (encoder == TotpEncoder.steam) {
      var n = bin;
      final out = StringBuffer();
      for (var i = 0; i < 5; i++) {
        out.write(_steamAlphabet[n % _steamAlphabet.length]);
        n ~/= _steamAlphabet.length;
      }
      return out.toString();
    }
    var mod = 1;
    for (var i = 0; i < digits; i++) {
      mod *= 10;
    }
    return (bin % mod).toString().padLeft(digits, '0');
  }

  int secondsRemaining(DateTime time) {
    final s = time.toUtc().millisecondsSinceEpoch ~/ 1000;
    return period - (s % period);
  }

  String toUri() {
    final label = issuer.isEmpty
        ? Uri.encodeComponent(account)
        : '${Uri.encodeComponent(issuer)}:${Uri.encodeComponent(account)}';
    final q = <String, String>{
      'secret': secret,
      if (issuer.isNotEmpty) 'issuer': issuer,
      'algorithm': algorithm.label,
      'digits': '$digits',
      'period': '$period',
      if (encoder == TotpEncoder.steam) 'encoder': 'steam',
    };
    return Uri(
      scheme: 'otpauth',
      host: 'totp',
      path: '/$label',
      queryParameters: q,
    ).toString().replaceFirst('%253A', ':').replaceFirst('%3A', ':');
  }

  @override
  List<Object?> get props => [
    secret,
    issuer,
    account,
    digits,
    period,
    algorithm,
    encoder,
  ];
}
