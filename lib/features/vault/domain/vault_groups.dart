import '../../autofill/domain/autofill_matcher.dart';
import 'vault_entry.dart';

/// One row of the vault list: a single entry, or a domain holding several.
sealed class VaultRow {
  const VaultRow();
}

class EntryRow extends VaultRow {
  const EntryRow(this.entry);
  final VaultEntry entry;
}

class DomainRow extends VaultRow {
  const DomainRow(this.domain, this.entries);
  final String domain;

  /// Ordered by host, so each subdomain's logins sit together.
  final List<VaultEntry> entries;
}

abstract final class VaultGroups {
  /// The website an entry belongs to; null for notes, keys without an
  /// address and app links.
  static String? hostOf(VaultEntry e) {
    final url = e.url.trim();
    if (url.startsWith('android:')) return null;
    final h = Domains.hostOf(url);
    return h != null && h.startsWith('www.') ? h.substring(4) : h;
  }

  /// Entries sharing a main domain become one [DomainRow], placed where the
  /// first of them was. Order is otherwise unchanged.
  static List<VaultRow> of(List<VaultEntry> entries) {
    String? domainOf(VaultEntry e) {
      final h = hostOf(e);
      return h == null ? null : Domains.registrable(h);
    }

    final byDomain = <String, List<VaultEntry>>{};
    for (final e in entries) {
      final d = domainOf(e);
      if (d != null) (byDomain[d] ??= []).add(e);
    }
    final rows = <VaultRow>[];
    final done = <String>{};
    for (final e in entries) {
      final d = domainOf(e);
      final group = byDomain[d];
      if (d == null || group!.length < 2) {
        rows.add(EntryRow(e));
      } else if (done.add(d)) {
        final sorted = [...group]
          ..sort((a, b) => hostOf(a)!.compareTo(hostOf(b)!));
        rows.add(DomainRow(d, sorted));
      }
    }
    return rows;
  }
}
