import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/transfer/chromium_import.dart';
import 'package:kavach/features/transfer/importer.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

void main() {
  test('titleForUrl strips scheme and www', () {
    expect(
      Importer.titleForUrl('https://www.github.com/login', 'x'),
      'github.com',
    );
    expect(
      Importer.titleForUrl('https://accounts.google.com', 'x'),
      'accounts.google.com',
    );
    expect(Importer.titleForUrl('', 'ann@example.com'), 'ann@example.com');
    expect(Importer.titleForUrl('', ''), '(untitled)');
  });

  test('fromBrowserLogins builds login entries with fresh ids', () {
    var n = 0;
    final out = Importer.fromBrowserLogins(
      const [
        ImportedLogin(
          url: 'https://www.github.com/',
          username: 'ann',
          password: 'p1',
        ),
        ImportedLogin(url: '', username: 'bob', password: 'p2'),
      ],
      now: DateTime(2026),
      newId: () => 'id${n++}',
    );
    expect(out, hasLength(2));
    expect(out[0].type, EntryType.login);
    expect(out[0].title, 'github.com');
    expect(out[0].username, 'ann');
    expect(out[0].password, 'p1');
    expect(out[0].id, 'id0');
    expect(out[1].title, 'bob');
    expect(out[1].id, 'id1');
  });
}
