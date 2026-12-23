import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/icons/icon_fetcher.dart';
import 'package:kavach/features/icons/site_icons.dart';
import 'package:kavach/features/sync/sync_service.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 9]);

Future<(VaultRepository, SiteIcons, SyncService)> device(
  String name, {
  required bool reachable,
  List<VaultEntry> entries = const [],
}) async {
  final repo = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await repo.create('correct horse battery staple');
  await repo.upsertMany(entries);
  final icons = SiteIcons(
    repo: repo,
    store: InMemoryIconStore(),
    fetcher: IconFetcher(
      client: MockClient(
        (_) async =>
            reachable ? http.Response.bytes(png, 200) : http.Response('', 503),
      ),
    ),
  );
  await icons.setEnabled(true);
  final sync = SyncService(repo, defaultName: name, tcpPort: 0)
    ..confirmer = ((_, _) async => true)
    ..icons = icons;
  return (repo, icons, sync);
}

void main() {
  test('a device that cannot reach a site gets its icon by sync', () async {
    final (_, a, syncA) = await device(
      'Mac',
      reachable: true,
      entries: [
        VaultEntry(
          id: '1',
          title: 'Server',
          url: 'https://vm.example.com',
          updatedAt: DateTime.utc(2026),
        ),
      ],
    );
    final (_, b, syncB) = await device('Phone', reachable: false);
    a.iconFor('vm.example.com');
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await syncB.start();
    await syncA.syncWith(InternetAddress.loopbackIPv4, syncB.port!);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(b.iconFor('vm.example.com'), png);
    await syncA.dispose();
    await syncB.dispose();
  });
}
