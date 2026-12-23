import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/domain/password_audit.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

final now = DateTime.utc(2026, 6, 1);

VaultEntry e(
  String id,
  String pw, {
  DateTime? updated,
  EntryType type = EntryType.login,
}) => VaultEntry(
  id: id,
  title: 'T$id',
  password: pw,
  updatedAt: updated ?? now,
  type: type,
);

void main() {
  test('a strong, unique, recent password has no findings', () {
    final r = PasswordAudit.run([e('1', 'Tr0ub4dor&3-horse-staple-XQ')], now);
    expect(r.findings, isEmpty);
    expect(r.isClean, isTrue);
  });

  test('flags weak passwords', () {
    final r = PasswordAudit.run([e('1', 'password')], now);
    expect(r.of(AuditIssue.weak).map((f) => f.entryId), ['1']);
  });

  test('flags reuse on every entry that shares a password', () {
    final r = PasswordAudit.run([
      e('1', 'Tr0ub4dor&3-horse-staple-XQ'),
      e('2', 'Tr0ub4dor&3-horse-staple-XQ'),
      e('3', 'Different-Passw0rd-Entirely!'),
    ], now);
    expect(
      r.of(AuditIssue.reused).map((f) => f.entryId),
      unorderedEquals(['1', '2']),
    );
  });

  test('flags passwords not changed for a year', () {
    final r = PasswordAudit.run([
      e(
        '1',
        'Tr0ub4dor&3-horse-staple-XQ',
        updated: now.subtract(const Duration(days: 400)),
      ),
      e(
        '2',
        'Different-Passw0rd-Entirely!',
        updated: now.subtract(const Duration(days: 100)),
      ),
    ], now);
    expect(r.of(AuditIssue.old).map((f) => f.entryId), ['1']);
  });

  test('empty passwords and notes are ignored', () {
    final r = PasswordAudit.run([
      e('1', ''),
      e('2', '', type: EntryType.note),
      e('3', ''),
    ], now);
    expect(r.findings, isEmpty);
  });

  test('one entry can have several findings and the summary counts them', () {
    final r = PasswordAudit.run([
      e('1', 'password', updated: now.subtract(const Duration(days: 500))),
      e('2', 'password'),
    ], now);
    expect(r.of(AuditIssue.weak), hasLength(2));
    expect(r.of(AuditIssue.reused), hasLength(2));
    expect(r.of(AuditIssue.old), hasLength(1));
    expect(r.entriesWithIssues, 2);
  });
}
