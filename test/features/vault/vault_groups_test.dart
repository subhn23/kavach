import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:kavach/features/vault/domain/vault_groups.dart';

VaultEntry e(String id, String url) =>
    VaultEntry(id: id, title: id, url: url, updatedAt: DateTime.utc(2026));

String show(VaultRow r) => switch (r) {
  EntryRow(:final entry) => entry.id,
  DomainRow(:final domain, :final entries) =>
    '$domain[${entries.map((x) => x.id).join(',')}]',
};

void main() {
  test('subdomains of one domain are grouped, ordered by host', () {
    final rows = VaultGroups.of([
      e('b', 'https://vm.example.com:8006'),
      e('solo', 'other.org'),
      e('a', 'https://mail.example.com/login'),
      e('w', 'www.example.com'),
      e('note', ''),
    ]).map(show);
    expect(rows, ['example.com[w,a,b]', 'solo', 'note']);
  });

  test('two-part suffixes and addresses are not merged wrongly', () {
    final rows = VaultGroups.of([
      e('1', 'a.co.in'),
      e('2', 'b.co.in'),
      e('3', 'http://192.168.1.2'),
      e('4', 'http://192.168.1.3'),
      e('5', 'android://hash@com.example.app/'),
      e('6', 'android://hash@com.example.two/'),
    ]).map(show);
    expect(rows, ['1', '2', '3', '4', '5', '6']);
  });
}
