import 'dart:convert';
import 'dart:typed_data';

import '../../core/crypto/vault_crypto.dart';
import '../vault/domain/vault_entry.dart';
import 'csv.dart';

abstract final class Exporter {
  static const plainWarning =
      'This file is unencrypted. Anyone who can open it can read every '
      'password. Delete it as soon as you have finished.';

  static const csvHeader = [
    'title',
    'type',
    'username',
    'password',
    'url',
    'notes',
    'tags',
    'favorite',
    'totp',
    'expires',
    'rotation_days',
  ];

  static String csv(List<VaultEntry> entries) => Csv.write([
    csvHeader,
    for (final e in entries)
      [
        e.title,
        e.type.name,
        e.username,
        e.password,
        e.url,
        e.notes,
        e.tags.join(';'),
        e.favorite ? '1' : '0',
        e.totpUri ?? '',
        e.expiresAt?.toUtc().toIso8601String() ?? '',
        e.rotationDays?.toString() ?? '',
      ],
  ]);

  static String json(List<VaultEntry> entries) => jsonEncode({
    'kavach': 1,
    'entries': [for (final e in entries) e.toJson()],
  });

  /// Encrypted with a password chosen for this export (not the master
  /// password), in the same authenticated format as the vault itself.
  static Future<Uint8List> encrypted(
    List<VaultEntry> entries,
    String password,
    VaultCrypto crypto,
  ) => crypto.encryptWithPassword(
    Uint8List.fromList(utf8.encode(json(entries))),
    password,
  );
}
