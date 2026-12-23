import 'dart:io';

/// Kavach for macOS used to run sandboxed, which kept its files inside the app
/// container. Copies them to the normal location once. The originals are left
/// where they are, and nothing existing is ever overwritten.
Future<void> migrateFromSandbox({
  required Directory from,
  required Directory to,
}) async {
  final vault = File('${to.path}/vault.kvch');
  if (vault.existsSync() || !File('${from.path}/vault.kvch').existsSync()) {
    return;
  }
  await to.create(recursive: true);
  // The vault goes last, so an interrupted copy is retried next start.
  for (final name in ['settings.json', 'vault.kvch.bak', 'vault.kvch']) {
    final source = File('${from.path}/$name');
    if (source.existsSync()) await source.copy('${to.path}/$name');
  }
}
