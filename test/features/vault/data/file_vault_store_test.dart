import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/vault/data/vault_store.dart';

void main() {
  late Directory dir;
  late File target;
  late FileVaultStore store;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('kavach_store');
    target = File('${dir.path}/vault.kvh');
    store = FileVaultStore(target);
  });
  tearDown(() => dir.delete(recursive: true));

  Uint8List b(String s) => Uint8List.fromList(s.codeUnits);

  test('read returns null when no vault exists', () async {
    expect(await store.read(), isNull);
    expect(await store.exists(), isFalse);
  });

  test('write then read round-trips bytes', () async {
    await store.write(b('one'));
    expect(await store.read(), b('one'));
    expect(await store.exists(), isTrue);
  });

  test('overwrite keeps the previous version as .bak', () async {
    await store.write(b('one'));
    await store.write(b('two'));
    expect(await store.read(), b('two'));
    expect(await File('${target.path}.bak').readAsBytes(), b('one'));
  });

  test('leaves no temp file behind after a write', () async {
    await store.write(b('one'));
    await store.write(b('two'));
    final names = dir.listSync().map((e) => e.uri.pathSegments.last).toSet();
    expect(names, {'vault.kvh', 'vault.kvh.bak'});
  });

  test('a stale temp file from a crashed write never affects reads', () async {
    await store.write(b('good'));
    await File('${target.path}.tmp').writeAsBytes(b('half-writt'));
    expect(await store.read(), b('good'));
    await store.write(b('next')); // and the next write recovers cleanly
    expect(await store.read(), b('next'));
  });

  test('readBackup returns the previous version or null', () async {
    expect(await store.readBackup(), isNull);
    await store.write(b('one'));
    await store.write(b('two'));
    expect(await store.readBackup(), b('one'));
  });
}
