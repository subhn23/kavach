import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/platform/sandbox_migration.dart';

void main() {
  late Directory root, from, to;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('kavach_mig');
    from = Directory('${root.path}/old')..createSync();
    to = Directory('${root.path}/new');
  });
  tearDown(() => root.delete(recursive: true));

  String read(Directory d, String f) => File('${d.path}/$f').readAsStringSync();
  void write(Directory d, String f, String v) =>
      File('${d.path}/$f').writeAsStringSync(v);

  test('copies the vault and settings, keeping the originals', () async {
    write(from, 'vault.kvch', 'v');
    write(from, 'settings.json', 's');
    await migrateFromSandbox(from: from, to: to);
    expect(read(to, 'vault.kvch'), 'v');
    expect(read(to, 'settings.json'), 's');
    expect(read(from, 'vault.kvch'), 'v');
  });

  test('never overwrites an existing vault', () async {
    write(from, 'vault.kvch', 'old');
    to.createSync();
    write(to, 'vault.kvch', 'current');
    await migrateFromSandbox(from: from, to: to);
    expect(read(to, 'vault.kvch'), 'current');
  });

  test('does nothing without an old vault', () async {
    await migrateFromSandbox(from: from, to: to);
    expect(to.existsSync(), isFalse);
  });
}
