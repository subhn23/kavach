import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

void main() {
  final now = DateTime.utc(2026, 12, 23);
  VaultEntry entry({DateTime? expiresAt}) => VaultEntry(
    id: '1',
    title: 'GitHub',
    updatedAt: now,
    expiresAt: expiresAt,
  );

  group('VaultEntry.expiryStatus', () {
    test('none when no expiry is set', () {
      expect(entry().expiryStatus(now), ExpiryStatus.none);
    });

    test('ok when far in the future', () {
      expect(
        entry(expiresAt: now.add(const Duration(days: 60))).expiryStatus(now),
        ExpiryStatus.ok,
      );
    });

    test('expiringSoon within the warning window (default 14 days)', () {
      expect(
        entry(expiresAt: now.add(const Duration(days: 14))).expiryStatus(now),
        ExpiryStatus.expiringSoon,
      );
      expect(
        entry(expiresAt: now.add(const Duration(days: 1))).expiryStatus(now),
        ExpiryStatus.expiringSoon,
      );
    });

    test('expired once the date has passed', () {
      expect(
        entry(expiresAt: now.subtract(const Duration(seconds: 1)))
            .expiryStatus(now),
        ExpiryStatus.expired,
      );
    });

    test('custom warning window', () {
      final e = entry(expiresAt: now.add(const Duration(days: 20)));
      expect(e.expiryStatus(now, warnDays: 30), ExpiryStatus.expiringSoon);
    });
  });

  test(
    'rotated() resets expiry by the rotation period and bumps updatedAt',
    () {
      final e = entry(expiresAt: now).copyWith(rotationDays: 90);
      final later = now.add(const Duration(days: 2));
      final r = e.rotated(newPassword: 'n3w', at: later);
      expect(r.password, 'n3w');
      expect(r.expiresAt, later.add(const Duration(days: 90)));
      expect(r.updatedAt, later);
    },
  );

  test(
    'rotated() without a rotation period clears nothing and keeps expiry',
    () {
      final e = entry(expiresAt: now);
      expect(e.rotated(newPassword: 'x', at: now).expiresAt, now);
    },
  );

  test('JSON round-trip, including recovery codes', () {
    final e = entry(expiresAt: now)
        .copyWith(password: 'p', totpUri: 'otpauth://totp/x?secret=GEZDGNBV');
    expect(VaultEntry.fromJson(e.toJson()), e);
  });
}
