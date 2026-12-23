@TestOn('mac-os')
library;

import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/transfer/chromium_import.dart';
import 'package:kavach/platform/mac_browser_reader.dart';

/// A made-up Edge profile: nothing here touches the real browser or Keychain.
void main() {
  late Directory root;
  setUp(
    () async => root = await Directory.systemTemp.createTemp('kavach_edge'),
  );
  tearDown(() => root.delete(recursive: true));

  test('counts, reads and decrypts a synthetic profile', () async {
    final key = await ChromiumCrypto.deriveKey('test-key');
    final box = await AesCbc.with128bits(macAlgorithm: MacAlgorithm.empty)
        .encrypt(
          'made-up-password'.codeUnits,
          secretKey: key,
          nonce: List.filled(16, 0x20),
        );
    final hex = [
      ...'v10'.codeUnits,
      ...box.cipherText,
    ].map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final profile = Directory('${root.path}/Microsoft Edge/Default')
      ..createSync(recursive: true);
    final r = await Process.run('/usr/bin/sqlite3', [
      '${profile.path}/Login Data',
      'CREATE TABLE logins(origin_url TEXT, username_value TEXT, '
          'password_value BLOB, blacklisted_by_user INTEGER);'
          "INSERT INTO logins VALUES('https://example.com/','ann',X'$hex',0);"
          "INSERT INTO logins VALUES('https://never.example/','',X'',1);",
    ]);
    expect(r.exitCode, 0);

    final services = <String>[];
    final reader = MacBrowserReader(
      appSupport: root.path,
      safeStorage: (s) async {
        services.add(s);
        return 'test-key';
      },
    );
    final found = await reader.detect();
    expect(found.single.id, 'edge');
    expect(found.single.loginCount, 1);
    expect(services, isEmpty, reason: 'detecting never asks for the key');

    final result = await reader.read('edge');
    expect(services, ['Microsoft Edge Safe Storage']);
    expect(result.failed, 0);
    expect(result.logins.single.username, 'ann');
    expect(result.logins.single.password, 'made-up-password');
  });
}
