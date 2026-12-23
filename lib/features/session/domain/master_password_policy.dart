import 'dart:math';

enum MasterPasswordIssue { tooShort, mismatch, tooWeak }

/// How strong a password is: estimated [bits] and a [level] from 0 to 4.
class PasswordStrength {
  const PasswordStrength(this.bits, this.level);
  final double bits;
  final int level;

  String get label => MasterPasswordPolicy.labels[level];
}

/// Rules for choosing a master password. The vault cannot be recovered if the
/// password is lost, so the rules aim to stop easy guesses, not to be fussy.
abstract final class MasterPasswordPolicy {
  static const minLength = 12;

  /// Below this the password is rejected even if long enough (e.g. "aaaa…").
  static const minBits = 40.0;

  static const labels = ['Very weak', 'Weak', 'Fair', 'Strong', 'Excellent'];

  /// Null when [password] is acceptable and matches [confirm].
  static MasterPasswordIssue? check(String password, String confirm) {
    if (password.runes.length < minLength) return MasterPasswordIssue.tooShort;
    if (password != confirm) return MasterPasswordIssue.mismatch;
    if (strength(password).bits < minBits) return MasterPasswordIssue.tooWeak;
    return null;
  }

  /// A deliberately conservative estimate: unique characters times the size of
  /// the character pool in use. Repeats add nothing.
  static PasswordStrength strength(String password) {
    if (password.isEmpty) return const PasswordStrength(0, 0);
    final runes = password.runes.toSet();
    var pool = 0;
    if (runes.any((r) => r >= 97 && r <= 122)) pool += 26;
    if (runes.any((r) => r >= 65 && r <= 90)) pool += 26;
    if (runes.any((r) => r >= 48 && r <= 57)) pool += 10;
    if (runes.any(
      (r) =>
          r < 128 &&
          !((r >= 97 && r <= 122) ||
              (r >= 65 && r <= 90) ||
              (r >= 48 && r <= 57)),
    )) {
      pool += 33;
    }
    if (runes.any((r) => r >= 128)) pool += 100;
    final bits = runes.length * (log(pool) / ln2);
    final level = bits < 28
        ? 0
        : bits < 36
        ? 1
        : bits < 60
        ? 2
        : bits < 80
        ? 3
        : 4;
    return PasswordStrength(bits, level);
  }
}
