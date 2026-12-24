import '../../autofill/domain/autofill_matcher.dart';
import 'vault_entry.dart';

/// One row of the vault list: a single entry, or a domain or local subnet
/// holding several.
sealed class VaultRow {
  const VaultRow();
}

class EntryRow extends VaultRow {
  const EntryRow(this.entry);
  final VaultEntry entry;
}

class DomainRow extends VaultRow {
  const DomainRow(this.domain, this.entries, {this.isSubnet = false});

  /// The main domain, a single address, or a subnet such as `192.168.1.0/24`.
  final String domain;

  /// True when [domain] names a subnet, so is not a website itself.
  final bool isSubnet;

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

  /// Entries sharing a main domain, or a local `/24` network, become one
  /// [DomainRow], placed where the first of them was. Order is otherwise
  /// unchanged. This only arranges the list: autofill still matches each
  /// address exactly.
  static List<VaultRow> of(List<VaultEntry> entries) {
    String? groupOf(VaultEntry e) {
      final h = hostOf(e);
      if (h == null) return null;
      return _subnetOf(h) ?? Domains.registrable(h);
    }

    final groups = <String, List<VaultEntry>>{};
    for (final e in entries) {
      final g = groupOf(e);
      if (g != null) (groups[g] ??= []).add(e);
    }
    final rows = <VaultRow>[];
    final done = <String>{};
    for (final e in entries) {
      final g = groupOf(e);
      final group = groups[g];
      if (g == null || group!.length < 2) {
        rows.add(EntryRow(e));
      } else if (done.add(g)) {
        final sorted = [...group]
          ..sort((a, b) => _sortKey(a).compareTo(_sortKey(b)));
        final hosts = {for (final x in sorted) hostOf(x)!};
        // Several logins for one machine are named after the machine.
        rows.add(
          g.endsWith('/24') && hosts.length == 1
              ? DomainRow(hosts.single, sorted)
              : DomainRow(g, sorted, isSubnet: g.endsWith('/24')),
        );
      }
    }
    return rows;
  }

  static List<int>? _ipv4(String host) {
    final parts = host.split('.');
    if (parts.length != 4) return null;
    final bytes = [for (final p in parts) int.tryParse(p) ?? -1];
    return bytes.every((b) => b >= 0 && b <= 255) ? bytes : null;
  }

  /// The `/24` of a private address (RFC 1918). Neighbouring public addresses
  /// often belong to different people, so they are left alone.
  static String? _subnetOf(String host) {
    final b = _ipv4(host);
    if (b == null) return null;
    final local =
        b[0] == 10 ||
        (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
        (b[0] == 192 && b[1] == 168);
    return local ? '${b[0]}.${b[1]}.${b[2]}.0/24' : null;
  }

  /// Host order, with address numbers compared as numbers (.2 before .10).
  static String _sortKey(VaultEntry e) {
    final h = hostOf(e)!;
    return _ipv4(h)?.map((b) => '$b'.padLeft(3, '0')).join('.') ?? h;
  }
}
