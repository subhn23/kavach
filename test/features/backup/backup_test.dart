import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/backup/backup_service.dart';
import 'package:kavach/features/backup/backup_target.dart';
import 'package:kavach/features/backup/google_drive_target.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

const pw = 'correct horse battery staple';

class MemoryTarget implements BackupTarget {
  final files = <String, Uint8List>{};
  BackupException? fail;
  @override
  String get label => 'memory';
  @override
  Future<List<BackupInfo>> list() async {
    if (fail != null) throw fail!;
    return [
      for (final e in files.entries)
        BackupInfo(
          id: e.key,
          name: e.key,
          createdAt: BackupNames.parse(e.key)!,
          size: e.value.length,
        ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> upload(String name, Uint8List bytes) async {
    if (fail != null) throw fail!;
    files[name] = bytes;
  }

  @override
  Future<Uint8List> download(String id) async => files[id]!;
  @override
  Future<void> delete(String id) async => files.remove(id);
}

void main() {
  late InMemoryVaultStore store;
  late VaultRepository repo;
  late MemoryTarget target;
  var now = DateTime.utc(2026, 6, 1, 9);

  setUp(() async {
    now = DateTime.utc(2026, 6, 1, 9);
    store = InMemoryVaultStore();
    repo = VaultRepository(
      store: store,
      crypto: VaultCrypto(params: KdfParams.testOnly),
    );
    await repo.create(pw);
    await repo.upsert(
      VaultEntry(
        id: '1',
        title: 'GitHub',
        password: 'gh-secret-value',
        updatedAt: now,
      ),
    );
    target = MemoryTarget();
  });

  BackupService service({int keep = 3}) =>
      BackupService(repo, target, keep: keep, clock: () => now);

  test('a backup is the encrypted vault file, byte for byte', () async {
    final b = await service().backupNow();
    expect(b.name, 'kavach-20260601-090000.kvch');
    expect(target.files[b.name], store.bytes);
    expect(
      utf8.decode(target.files[b.name]!, allowMalformed: true),
      isNot(contains('gh-secret-value')),
    );
  });

  test('keeps only the newest copies', () async {
    final s = service(keep: 3);
    for (var i = 0; i < 5; i++) {
      now = now.add(const Duration(days: 1));
      await s.backupNow();
    }
    final names = (await s.versions()).map((v) => v.name).toList();
    expect(names, [
      'kavach-20260606-090000.kvch',
      'kavach-20260605-090000.kvch',
      'kavach-20260604-090000.kvch',
    ]);
  });

  test('isDue', () {
    final n = DateTime.utc(2026, 6, 10);
    expect(BackupService.isDue(last: null, everyDays: 7, now: n), isTrue);
    expect(
      BackupService.isDue(last: DateTime.utc(2026, 6, 5), everyDays: 7, now: n),
      isFalse,
    );
    expect(
      BackupService.isDue(last: DateTime.utc(2026, 6, 3), everyDays: 7, now: n),
      isTrue,
    );
    expect(BackupService.isDue(last: null, everyDays: 0, now: n), isFalse);
  });

  test(
    'automatic backup runs only when due and reports errors without throwing',
    () async {
      final s = service();
      expect(await s.runIfDue(7), isNull);
      expect(target.files, hasLength(1));
      now = now.add(const Duration(days: 2));
      expect(await s.runIfDue(7), isNull);
      expect(target.files, hasLength(1));
      target.fail = const BackupOffline();
      now = now.add(const Duration(days: 30));
      expect(await s.runIfDue(7), isA<BackupOffline>());
    },
  );

  test('restore with the wrong password changes nothing', () async {
    final s = service();
    final b = await s.backupNow();
    await repo.upsert(VaultEntry(id: '2', title: 'AWS', updatedAt: now));
    final before = store.bytes;
    await expectLater(s.restore(b, 'wrong password!!'), throwsA(anything));
    expect(store.bytes, before);
    expect(repo.isUnlocked, isTrue);
  });

  test(
    'restore replaces the vault, locks, and opens with that password',
    () async {
      final s = service();
      final b = await s.backupNow();
      await repo.upsert(VaultEntry(id: '2', title: 'AWS', updatedAt: now));
      await s.restore(b, pw);
      expect(repo.isUnlocked, isFalse);
      await repo.unlock(pw);
      expect(repo.entries.map((e) => e.title), ['GitHub']);
      // The replaced version is still available as the local .bak.
      expect(store.backup, isNotNull);
    },
  );

  group('FolderBackupTarget', () {
    late Directory dir;
    setUp(() async => dir = await Directory.systemTemp.createTemp('kavach_bk'));
    tearDown(() => dir.delete(recursive: true));

    test(
      'writes atomically, lists only Kavach backups, newest first',
      () async {
        final t = FolderBackupTarget(dir);
        await t.upload(
          'kavach-20260101-000000.kvch',
          Uint8List.fromList([1, 2]),
        );
        await t.upload('kavach-20260301-000000.kvch', Uint8List.fromList([3]));
        await File('${dir.path}/notes.txt').writeAsString('x');
        final l = await t.list();
        expect(l.map((b) => b.name), [
          'kavach-20260301-000000.kvch',
          'kavach-20260101-000000.kvch',
        ]);
        expect(await t.download(l.last.id), [1, 2]);
        expect(dir.listSync().where((f) => f.path.endsWith('.tmp')), isEmpty);
        await t.delete(l.last.id);
        expect(await t.list(), hasLength(1));
      },
    );

    test('a missing folder is reported clearly', () async {
      final t = FolderBackupTarget(Directory('${dir.path}/gone'));
      await expectLater(t.list(), throwsA(isA<BackupUnavailable>()));
    });
  });

  group('GoogleDriveTarget', () {
    test('lists from the hidden app folder with a bearer token', () async {
      late http.Request seen;
      final t = GoogleDriveTarget(
        () async => 'tok',
        client: MockClient((r) async {
          seen = r;
          return http.Response(
            jsonEncode({
              'files': [
                {
                  'id': 'a',
                  'name': 'kavach-20260101-000000.kvch',
                  'createdTime': '2026-01-01T00:00:00Z',
                  'size': '12',
                },
                {
                  'id': 'b',
                  'name': 'kavach-20260201-000000.kvch',
                  'createdTime': '2026-02-01T00:00:00Z',
                  'size': '13',
                },
              ],
            }),
            200,
          );
        }),
      );
      final l = await t.list();
      expect(seen.headers['Authorization'], 'Bearer tok');
      expect(seen.url.queryParameters['spaces'], 'appDataFolder');
      expect(l.map((b) => b.id), ['b', 'a']);
      expect(l.first.size, 13);
    });

    test('uploads multipart into appDataFolder with the exact bytes', () async {
      late http.Request seen;
      final t = GoogleDriveTarget(
        () async => 'tok',
        client: MockClient((r) async {
          seen = r;
          return http.Response('{"id":"x"}', 200);
        }),
      );
      await t.upload(
        'kavach-20260101-000000.kvch',
        Uint8List.fromList([0, 255, 7]),
      );
      expect(seen.url.queryParameters['uploadType'], 'multipart');
      final body = seen.bodyBytes;
      expect(
        utf8.decode(body, allowMalformed: true),
        contains('"parents":["appDataFolder"]'),
      );
      final marker = utf8.encode('application/octet-stream\r\n\r\n');
      final i = _indexOf(body, marker) + marker.length;
      expect(body.sublist(i, i + 3), [0, 255, 7]);
    });

    test('errors map to clear causes', () async {
      Future<void> expectErr(http.Response res, Matcher m) async {
        final t = GoogleDriveTarget(
          () async => 'tok',
          client: MockClient((_) async => res),
        );
        await expectLater(t.list(), throwsA(m));
      }

      await expectErr(http.Response('', 401), isA<BackupAuthRevoked>());
      await expectErr(
        http.Response(
          '{"error":{"errors":[{"reason":"storageQuotaExceeded"}]}}',
          403,
        ),
        isA<BackupQuotaExceeded>(),
      );
      await expectErr(http.Response('oops', 500), isA<BackupUnavailable>());
      final offline = GoogleDriveTarget(
        () async => 'tok',
        client: MockClient((_) async => throw http.ClientException('no route')),
      );
      await expectLater(offline.list(), throwsA(isA<BackupOffline>()));
      final signedOut = GoogleDriveTarget(
        () async => null,
        client: MockClient((_) async => http.Response('', 200)),
      );
      await expectLater(signedOut.list(), throwsA(isA<BackupAuthRevoked>()));
    });
  });
}

int _indexOf(List<int> hay, List<int> needle) {
  for (var i = 0; i <= hay.length - needle.length; i++) {
    var ok = true;
    for (var j = 0; j < needle.length; j++) {
      if (hay[i + j] != needle[j]) {
        ok = false;
        break;
      }
    }
    if (ok) return i;
  }
  return -1;
}
