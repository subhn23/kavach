import '../../../core/crypto/errors.dart';

typedef SchemaStep = Map<String, dynamic> Function(Map<String, dynamic> json);

/// Upgrades the decrypted JSON document from older schemas, one step at a
/// time. Step `n` turns schema `n` into schema `n + 1`. The file format
/// version (header) is separate and lives in `VaultCrypto`.
class SchemaMigrator {
  const SchemaMigrator({required this.current, required this.steps});

  /// Kavach's own schema history. Add a step here when the JSON changes in a
  /// way old data cannot satisfy, and bump [current].
  static const kavach = SchemaMigrator(current: 1, steps: {});

  final int current;
  final Map<int, SchemaStep> steps;

  Map<String, dynamic> migrate(Map<String, dynamic> json) {
    final v = json['schema'];
    if (v is! int) throw const InvalidVaultFormat('Missing schema version');
    if (v > current) throw UnsupportedVaultVersion(v);
    var out = json;
    for (var from = v; from < current; from++) {
      final step = steps[from];
      if (step == null) {
        throw InvalidVaultFormat('No migration from schema $from');
      }
      out = {...step(out), 'schema': from + 1};
    }
    return out;
  }
}
