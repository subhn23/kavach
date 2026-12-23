import 'dart:convert';

import 'base32.dart';
import 'google_migration.dart';
import 'hotp.dart';
import 'totp.dart';

class OtpAccount {
  const OtpAccount({
    required this.uri,
    required this.issuer,
    required this.account,
    required this.isHotp,
  });
  final String uri;
  final String issuer;
  final String account;
  final bool isHotp;
}

class OtpInputResult {
  const OtpInputResult(this.accounts, {this.skipped = 0});
  final List<OtpAccount> accounts;
  final int skipped;
}

/// Turns whatever the user pasted or scanned into canonical `otpauth://` URIs.
abstract final class OtpInput {
  static OtpInputResult parse(
    String raw, {
    String issuer = '',
    String account = '',
  }) {
    final text = raw.trim();
    if (text.isEmpty) throw const FormatException('Enter a secret or a link.');
    if (text.startsWith('{')) return _aegis(text);
    if (text.startsWith('otpauth-migration://')) {
      final m = GoogleMigration.parse(text);
      return OtpInputResult([
        for (final t in m.totps) _fromTotp(t),
        for (final h in m.hotps) _fromHotp(h),
      ], skipped: m.skipped);
    }
    if (text.startsWith('otpauth://hotp')) {
      return OtpInputResult([_fromHotp(Hotp.fromUri(text))]);
    }
    if (text.startsWith('otpauth://')) {
      try {
        return OtpInputResult([_fromTotp(Totp.fromUri(text))]);
      } on ArgumentError catch (e) {
        throw FormatException('${e.message}');
      }
    }
    if (text.contains('://')) {
      throw const FormatException('This is not an authenticator link.');
    }
    final secret = text.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
    if (!RegExp(r'^[A-Z2-7]+=*$').hasMatch(secret) || secret.length < 8) {
      throw const FormatException(
        'The secret should be at least 8 letters and digits (A–Z, 2–7).',
      );
    }
    try {
      Base32.decode(secret);
      return OtpInputResult([
        _fromTotp(Totp(secret: secret, issuer: issuer, account: account)),
      ]);
    } on ArgumentError catch (e) {
      throw FormatException('${e.message}');
    }
  }

  /// Aegis plain (unencrypted) JSON export. Encrypted Aegis exports must be
  /// exported again without encryption first.
  static OtpInputResult _aegis(String text) {
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(text) as Map<String, dynamic>;
    } catch (_) {
      throw const FormatException('This is not a valid export file.');
    }
    final db = m['db'];
    if (db is String) {
      throw const FormatException(
        'This Aegis export is encrypted. In Aegis, export again without encryption, import, then delete that file.',
      );
    }
    if (db is! Map<String, dynamic> || db['entries'] is! List) {
      throw const FormatException('This is not an Aegis export.');
    }
    final out = <OtpAccount>[];
    var skipped = 0;
    for (final e in (db['entries'] as List).whereType<Map<String, dynamic>>()) {
      try {
        final info = e['info'] as Map<String, dynamic>;
        final type = '${e['type']}'.toLowerCase();
        final secret = '${info['secret']}'.replaceAll(' ', '').toUpperCase();
        final issuer = '${e['issuer'] ?? ''}';
        final account = '${e['name'] ?? ''}';
        final digits = (info['digits'] as num?)?.toInt() ?? 6;
        final algo = TotpAlgorithm.parse(info['algo'] as String?);
        switch (type) {
          case 'totp' || 'steam':
            out.add(
              _fromTotp(
                Totp(
                  secret: secret,
                  issuer: issuer,
                  account: account,
                  digits: type == 'steam' ? 6 : digits,
                  period: (info['period'] as num?)?.toInt() ?? 30,
                  algorithm: algo,
                  encoder: type == 'steam'
                      ? TotpEncoder.steam
                      : TotpEncoder.numeric,
                ),
              ),
            );
          case 'hotp':
            out.add(
              _fromHotp(
                Hotp(
                  secret: secret,
                  issuer: issuer,
                  account: account,
                  digits: digits,
                  counter: (info['counter'] as num?)?.toInt() ?? 0,
                  algorithm: algo,
                ),
              ),
            );
          default:
            skipped++;
        }
      } catch (_) {
        skipped++;
      }
    }
    if (out.isEmpty) {
      throw const FormatException('No supported accounts in this export.');
    }
    return OtpInputResult(out, skipped: skipped);
  }

  static OtpAccount _fromTotp(Totp t) => OtpAccount(
    uri: t.toUri(),
    issuer: t.issuer,
    account: t.account,
    isHotp: false,
  );

  static OtpAccount _fromHotp(Hotp h) => OtpAccount(
    uri: h.toUri(),
    issuer: h.issuer,
    account: h.account,
    isHotp: true,
  );
}
