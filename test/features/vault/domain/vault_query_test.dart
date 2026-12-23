import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:kavach/features/vault/domain/vault_query.dart';

final now = DateTime.utc(2026, 6, 1);

VaultEntry e(
  String id,
  String title, {
  EntryType type = EntryType.login,
  List<String> tags = const [],
  bool favorite = false,
  DateTime? expiresAt,
  String username = '',
  String url = '',
}) => VaultEntry(
  id: id,
  title: title,
  updatedAt: now,
  type: type,
  tags: tags,
  favorite: favorite,
  expiresAt: expiresAt,
  username: username,
  url: url,
);

void main() {
  final all = [
    e(
      '1',
      'GitHub',
      tags: ['dev'],
      username: 'ann@x.io',
      url: 'https://github.com',
    ),
    e(
      '2',
      'AWS root',
      type: EntryType.apiKey,
      tags: ['dev', 'cloud'],
      expiresAt: now.add(const Duration(days: 3)),
    ),
    e('3', 'Bank', favorite: true, tags: ['money']),
    e('4', 'Old VPN', expiresAt: now.subtract(const Duration(days: 1))),
    e('5', 'Server key', type: EntryType.encryptionKey),
  ];

  List<String> ids(VaultQuery q) => q.apply(all, now).map((x) => x.id).toList();

  test('empty query returns everything, favourites first then by title', () {
    expect(ids(const VaultQuery()), ['3', '2', '1', '4', '5']);
  });

  test('text matches title, username, url and tags, ignoring case', () {
    expect(ids(const VaultQuery(text: 'GITHUB')), ['1']);
    expect(ids(const VaultQuery(text: 'ann@x')), ['1']);
    expect(ids(const VaultQuery(text: 'cloud')), ['2']);
    expect(ids(const VaultQuery(text: 'zzz')), isEmpty);
  });

  test('text is trimmed and never matches secrets', () {
    final withPw = [e('9', 'Plain').copyWith(password: 'hunter2hunter2')];
    expect(const VaultQuery(text: 'hunter2').apply(withPw, now), isEmpty);
    expect(const VaultQuery(text: '  plain ').apply(withPw, now), hasLength(1));
  });

  test('filters by type, tag and favourites together', () {
    expect(ids(const VaultQuery(type: EntryType.apiKey)), ['2']);
    expect(ids(const VaultQuery(tag: 'dev')), ['2', '1']);
    expect(ids(const VaultQuery(onlyFavorites: true)), ['3']);
    expect(ids(const VaultQuery(tag: 'dev', type: EntryType.login)), ['1']);
  });

  test('needs-rotation shows expired and expiring-soon only', () {
    expect(ids(const VaultQuery(onlyNeedsRotation: true)), ['2', '4']);
  });

  test('allTags lists each tag once, sorted', () {
    expect(VaultQuery.allTags(all), ['cloud', 'dev', 'money']);
  });
}
