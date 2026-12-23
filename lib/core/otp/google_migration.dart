import 'dart:convert';
import 'dart:typed_data';

import 'base32.dart';
import 'hotp.dart';
import 'totp.dart';

class MigrationResult {
  const MigrationResult(this.totps, this.hotps, this.skipped);
  final List<Totp> totps;
  final List<Hotp> hotps;

  /// Accounts that use something we do not support (MD5) or had no secret.
  final int skipped;
}

/// Reads Google Authenticator's `otpauth-migration://offline?data=…` export.
/// The payload is a small protobuf; only the fields we need are decoded.
abstract final class GoogleMigration {
  static MigrationResult parse(String uri) {
    final u = Uri.tryParse(uri);
    if (u == null || u.scheme != 'otpauth-migration') {
      throw FormatException('Not an otpauth-migration URI', uri);
    }
    final data = u.queryParameters['data'];
    if (data == null || data.isEmpty) {
      throw const FormatException('Missing data');
    }
    final Uint8List bytes;
    try {
      bytes = base64.decode(base64.normalize(data.replaceAll(' ', '+')));
    } on FormatException {
      throw const FormatException('Data is not valid base64');
    }
    final totps = <Totp>[];
    final hotps = <Hotp>[];
    var skipped = 0;
    final r = _Reader(bytes);
    while (!r.done) {
      final tag = r.varint();
      final field = tag >> 3;
      final wire = tag & 7;
      if (field == 1 && wire == 2) {
        final p = _parseOtp(r.bytes());
        if (p == null) {
          skipped++;
        } else if (p is Totp) {
          totps.add(p);
        } else if (p is Hotp) {
          hotps.add(p);
        }
      } else {
        r.skip(wire);
      }
    }
    return MigrationResult(totps, hotps, skipped);
  }

  static Object? _parseOtp(Uint8List b) {
    final r = _Reader(b);
    var secret = Uint8List(0);
    var name = '';
    var issuer = '';
    var algo = 1;
    var digitsEnum = 1;
    var type = 2;
    var counter = 0;
    while (!r.done) {
      final tag = r.varint();
      final wire = tag & 7;
      switch (tag >> 3) {
        case 1 when wire == 2:
          secret = r.bytes();
        case 2 when wire == 2:
          name = utf8.decode(r.bytes(), allowMalformed: true);
        case 3 when wire == 2:
          issuer = utf8.decode(r.bytes(), allowMalformed: true);
        case 4 when wire == 0:
          algo = r.varint();
        case 5 when wire == 0:
          digitsEnum = r.varint();
        case 6 when wire == 0:
          type = r.varint();
        case 7 when wire == 0:
          counter = r.varint();
        default:
          r.skip(wire);
      }
    }
    if (secret.isEmpty) return null;
    final algorithm = switch (algo) {
      0 || 1 => TotpAlgorithm.sha1,
      2 => TotpAlgorithm.sha256,
      3 => TotpAlgorithm.sha512,
      _ => null,
    };
    if (algorithm == null) return null;
    final digits = digitsEnum == 2 ? 8 : 6;
    var account = name;
    final colon = name.indexOf(':');
    if (colon >= 0) {
      if (issuer.isEmpty) issuer = name.substring(0, colon);
      account = name.substring(colon + 1).trim();
    }
    final b32 = Base32.encode(secret);
    return type == 1
        ? Hotp(
            secret: b32,
            issuer: issuer,
            account: account,
            digits: digits,
            counter: counter,
            algorithm: algorithm,
          )
        : Totp(
            secret: b32,
            issuer: issuer,
            account: account,
            digits: digits,
            algorithm: algorithm,
          );
  }
}

class _Reader {
  _Reader(this._b);
  final Uint8List _b;
  int _i = 0;

  bool get done => _i >= _b.length;

  int varint() {
    var shift = 0;
    var result = 0;
    while (true) {
      if (_i >= _b.length || shift > 63) {
        throw const FormatException('Truncated payload');
      }
      final byte = _b[_i++];
      result |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return result;
      shift += 7;
    }
  }

  Uint8List bytes() {
    final n = varint();
    if (n < 0 || _i + n > _b.length) {
      throw const FormatException('Truncated payload');
    }
    final out = Uint8List.sublistView(_b, _i, _i + n);
    _i += n;
    return out;
  }

  void skip(int wire) {
    switch (wire) {
      case 0:
        varint();
      case 1:
        _advance(8);
      case 2:
        bytes();
      case 5:
        _advance(4);
      default:
        throw const FormatException('Unsupported wire type');
    }
  }

  void _advance(int n) {
    if (_i + n > _b.length) throw const FormatException('Truncated payload');
    _i += n;
  }
}
