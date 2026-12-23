import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/errors.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/transfer/csv.dart';
import 'package:kavach/features/transfer/exporter.dart';
import 'package:kavach/features/transfer/importer.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

final t0 = DateTime.utc(2026, 1, 1);
int n = 0;
String id() => 'id${n++}';

void main() {
  group('CSV', () {
    test('parses quotes, commas, doubled quotes and newlines in fields', () {
      final rows = Csv.parse(
        'a,b,c\r\n1,"x, y","he said ""hi"""\n"line1\nline2",,3\n',
      );
      expect(rows, [
        ['a', 'b', 'c'],
        ['1', 'x, y', 'he said "hi"'],
        ['line1\nline2', '', '3'],
      ]);
    });

    test('ignores a UTF-8 byte order mark and blank trailing lines', () {
      expect(Csv.parse('\uFEFFa,b\n1,2\n\n'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
    });

    test('rejects an unterminated quote', () {
      expect(() => Csv.parse('a,"b\n'), throwsFormatException);
    });

    test('write then parse round-trips awkward values', () {
      final rows = [
        ['a', 'b'],
        ['x,y', 'q"r'],
        ['multi\nline', ''],
      ];
      expect(Csv.parse(Csv.write(rows)), rows);
    });

    test('write guards against spreadsheet formula injection', () {
      final out = Csv.write([
        ['=cmd()', '+1', '-1', '@x', 'ok'],
      ]);
      expect(out.startsWith("'=cmd()"), isTrue);
      expect(out, contains("'+1"));
      expect(out, contains(",ok"));
    });
  });

  group('importer', () {
    test('Bitwarden CSV: login, folder as tag, favourite, totp', () {
      const csv =
          'folder,favorite,type,name,notes,fields,reprompt,login_uri,login_username,login_password,login_totp\n'
          'Work,1,login,GitHub,my note,,0,https://github.com,ann,pw1,otpauth://totp/GitHub:ann?secret=JBSWY3DPEHPK3PXP\n'
          ',0,note,Wifi,the code,,0,,,,\n';
      final r = Importer.parse(csv, now: t0, newId: id);
      expect(r.format, ImportFormat.bitwardenCsv);
      expect(r.entries, hasLength(2));
      final g = r.entries[0];
      expect(g.title, 'GitHub');
      expect(g.username, 'ann');
      expect(g.password, 'pw1');
      expect(g.url, 'https://github.com');
      expect(g.tags, ['Work']);
      expect(g.favorite, isTrue);
      expect(g.totpUri, startsWith('otpauth://totp/'));
      expect(g.notes, 'my note');
      expect(r.entries[1].type, EntryType.note);
    });

    test('Bitwarden JSON, including the ids being regenerated', () {
      final json = jsonEncode({
        'encrypted': false,
        'folders': [
          {'id': 'f1', 'name': 'Infra'},
        ],
        'items': [
          {
            'id': 'x',
            'folderId': 'f1',
            'type': 1,
            'name': 'Router',
            'notes': 'n',
            'favorite': true,
            'login': {
              'username': 'admin',
              'password': 'pw',
              'totp': null,
              'uris': [
                {'uri': 'http://192.168.0.1'},
              ],
            },
          },
          {
            'id': 'y',
            'type': 2,
            'name': 'Secret note',
            'notes': 'body',
            'favorite': false,
          },
        ],
      });
      final r = Importer.parse(json, now: t0, newId: id);
      expect(r.format, ImportFormat.bitwardenJson);
      expect(r.entries[0].tags, ['Infra']);
      expect(r.entries[0].url, 'http://192.168.0.1');
      expect(r.entries[0].id, isNot('x'));
      expect(r.entries[1].type, EntryType.note);
      expect(r.entries[1].notes, 'body');
    });

    test('Bitwarden JSON that is encrypted is refused with a clear error', () {
      expect(
        () => Importer.parse(
          '{"encrypted": true, "items": []}',
          now: t0,
          newId: id,
        ),
        throwsA(isA<ImportException>()),
      );
    });

    test('1Password and Chrome style CSVs are recognised by their headers', () {
      final op = Importer.parse(
        'Title,Website,Username,Password,Notes,Type\nBank,https://b.example,me,pw,,Login\n',
        now: t0,
        newId: id,
      );
      expect(op.entries.single.title, 'Bank');
      expect(op.entries.single.url, 'https://b.example');
      final chrome = Importer.parse(
        'name,url,username,password,note\nSite,https://s.example,u,p,hello\n',
        now: t0,
        newId: id,
      );
      expect(chrome.format, ImportFormat.genericCsv);
      expect(chrome.entries.single.notes, 'hello');
    });

    test('rows without any title or secret are skipped and counted', () {
      final r = Importer.parse(
        'name,url,username,password\n,,,\nOK,,u,p\n',
        now: t0,
        newId: id,
      );
      expect(r.entries, hasLength(1));
      expect(r.skipped, 1);
    });

    test('an unrecognised file is an error, never an empty success', () {
      expect(
        () => Importer.parse('hello world', now: t0, newId: id),
        throwsA(isA<ImportException>()),
      );
      expect(
        () => Importer.parse('', now: t0, newId: id),
        throwsA(isA<ImportException>()),
      );
      expect(
        () => Importer.parse('foo,bar\n1,2\n', now: t0, newId: id),
        throwsA(isA<ImportException>()),
      );
    });

    test(
      'Kavach CSV export imports back losslessly for the supported fields',
      () {
        final src = [
          VaultEntry(
            id: 'a',
            title: 'A, "quoted"',
            updatedAt: t0,
            username: 'u',
            password: 'p,w',
            url: 'https://a',
            notes: 'l1\nl2',
            tags: ['x', 'y'],
            favorite: true,
            type: EntryType.apiKey,
            totpUri: 'otpauth://totp/A:u?secret=JBSWY3DPEHPK3PXP',
          ),
        ];
        final back = Importer.parse(Exporter.csv(src), now: t0, newId: id);
        final e = back.entries.single;
        expect(back.format, ImportFormat.kavachCsv);
        expect(e.title, 'A, "quoted"');
        expect(e.password, 'p,w');
        expect(e.notes, 'l1\nl2');
        expect(e.tags, ['x', 'y']);
        expect(e.favorite, isTrue);
        expect(e.type, EntryType.apiKey);
        expect(e.totpUri, src.single.totpUri);
      },
    );
  });

  group('encrypted export', () {
    final crypto = VaultCrypto(params: KdfParams.testOnly);
    final src = [
      VaultEntry(
        id: 'a',
        title: 'Secret',
        updatedAt: t0,
        password: 'hunter2-hunter2',
      ),
    ];

    test(
      'round-trips with the export password and hides the content',
      () async {
        final bytes = await Exporter.encrypted(
          src,
          'export password 123',
          crypto,
        );
        expect(
          utf8.decode(bytes, allowMalformed: true),
          isNot(contains('hunter2')),
        );
        final back = await Importer.decryptExport(
          bytes,
          'export password 123',
          crypto,
        );
        expect(back.single.password, 'hunter2-hunter2');
        expect(back.single.id, 'a');
      },
    );

    test('a wrong password fails without partial data', () async {
      final bytes = await Exporter.encrypted(
        src,
        'export password 123',
        crypto,
      );
      await expectLater(
        Importer.decryptExport(bytes, 'wrong wrong wrong', crypto),
        throwsA(isA<WrongPasswordOrCorruptVault>()),
      );
    });

    test('plain JSON export warns by name and parses back', () {
      final json = Exporter.json(src);
      expect(Exporter.plainWarning, contains('unencrypted'));
      expect(jsonDecode(json)['entries'], hasLength(1));
    });
  });
}
