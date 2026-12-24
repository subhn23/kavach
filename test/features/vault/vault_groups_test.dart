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
      e('5', 'android://hash@com.example.app/'),
      e('6', 'android://hash@com.example.two/'),
    ]).map(show);
    expect(rows, ['1', '2', '5', '6']);
  });

  test('an app login joins the website it belongs to', () {
    final rows = VaultGroups.of([
      e('app', 'android://hash==@com.twitter.android/'),
      e('web', 'https://twitter.com/login'),
      e('bbc-app', 'android://hash@uk.co.bbc.news/'),
      e('bbc', 'bbc.co.uk'),
    ]).map(show);
    expect(rows, ['twitter.com[web,app]', 'bbc.co.uk[bbc,bbc-app]']);
  });

  test('an app login is matched to a website by its brand name', () {
    final rows = VaultGroups.of([
      e('mega-app', 'android://hash@mega.privacy.accounts.app/'),
      e('mega', 'https://mega.nz'),
      e('sbi', 'https://sbi.co.in'),
      e('sbi-app', 'android://hash@in.co.sbi.lotusintouch/'),
    ]).map(show);
    expect(rows, ['mega.nz[mega,mega-app]', 'sbi.co.in[sbi,sbi-app]']);
  });

  test('a brand is not guessed when unclear or from a later word', () {
    final rows = VaultGroups.of([
      e('two', 'android://hash@mega.privacy.accounts.app/'),
      e('nz', 'mega.nz'),
      e('io', 'mega.io'),
      e('p', 'privacy.com'),
    ]).map(show);
    expect(rows, ['two', 'nz', 'io', 'p']);
  });

  test('an app login alone never invents a website', () {
    final entries = [
      e('1', 'android://hash@com.twitter.android/'),
      e('2', 'android://hash@com.twitter.lite/'),
    ];
    expect(VaultGroups.of(entries).map(show), ['1', '2']);
    expect(VaultGroups.siteOf(entries.first, entries), isNull);
  });

  test('local addresses on one subnet are grouped, in numeric order', () {
    final rows = VaultGroups.of([
      e('ten', 'http://192.168.1.10'),
      e('nas', '192.168.1.2:5000'),
      e('other', 'http://192.168.2.2'),
      e('two-b', 'https://192.168.1.2:8006'),
      e('lab', '10.0.0.5'),
      e('lab2', 'ssh://root@10.0.0.9'),
      e('corp', '172.16.4.1'),
      e('corp2', '172.16.4.200'),
    ]).map(show);
    expect(rows, [
      '192.168.1.0/24[nas,two-b,ten]',
      'other',
      '10.0.0.0/24[lab,lab2]',
      '172.16.4.0/24[corp,corp2]',
    ]);
  });

  test('several logins for one address keep that address as the name', () {
    final rows = VaultGroups.of([
      e('a', 'http://192.168.1.2'),
      e('b', 'http://192.168.1.2:9000'),
    ]).map(show);
    expect(rows, ['192.168.1.2[a,b]']);
  });

  test('public addresses are not grouped by subnet', () {
    final rows = VaultGroups.of([
      e('1', '8.8.8.8'),
      e('2', '8.8.8.9'),
      e('3', '172.32.0.1'),
      e('4', '172.32.0.2'),
    ]).map(show);
    expect(rows, ['1', '2', '3', '4']);
  });
}
