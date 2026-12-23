import '../../session/domain/master_password_policy.dart';
import 'vault_entry.dart';

enum AuditIssue { weak, reused, old }

class AuditFinding {
  const AuditFinding(this.entryId, this.issue);
  final String entryId;
  final AuditIssue issue;
}

class AuditReport {
  const AuditReport(this.findings);
  final List<AuditFinding> findings;

  bool get isClean => findings.isEmpty;
  List<AuditFinding> of(AuditIssue i) =>
      findings.where((f) => f.issue == i).toList();
  int get entriesWithIssues => findings.map((f) => f.entryId).toSet().length;
}

abstract final class PasswordAudit {
  static const maxAgeDays = 365;

  /// Weak means fewer than 40 estimated bits (the master-password minimum).
  static AuditReport run(List<VaultEntry> entries, DateTime now) {
    final checked = entries
        .where((e) => e.type != EntryType.note && e.password.isNotEmpty)
        .toList();
    final byPassword = <String, List<VaultEntry>>{};
    for (final e in checked) {
      byPassword.putIfAbsent(e.password, () => []).add(e);
    }
    final out = <AuditFinding>[];
    for (final e in checked) {
      if (MasterPasswordPolicy.strength(e.password).bits <
          MasterPasswordPolicy.minBits) {
        out.add(AuditFinding(e.id, AuditIssue.weak));
      }
      if (byPassword[e.password]!.length > 1) {
        out.add(AuditFinding(e.id, AuditIssue.reused));
      }
      if (now.difference(e.updatedAt).inDays > maxAgeDays) {
        out.add(AuditFinding(e.id, AuditIssue.old));
      }
    }
    return AuditReport(out);
  }
}
