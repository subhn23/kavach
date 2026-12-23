import 'package:equatable/equatable.dart';

import 'errors.dart';

/// Argon2id parameters, stored (authenticated) in the vault header.
class KdfParams extends Equatable {
  const KdfParams({
    required this.memoryKiB,
    required this.iterations,
    required this.parallelism,
  });

  /// OWASP minimum recommendation: 19 MiB, t=2, p=1.
  static const standard = KdfParams(
    memoryKiB: 19 * 1024,
    iterations: 2,
    parallelism: 1,
  );

  /// Far too weak for real use. Exists so tests run in milliseconds.
  static const testOnly = KdfParams(
    memoryKiB: 64,
    iterations: 1,
    parallelism: 1,
  );

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  // Bounds protect against a malicious file asking for gigabytes of RAM.
  static const _maxMemoryKiB = 1024 * 1024; // 1 GiB
  static const _maxIterations = 10;
  static const _maxParallelism = 16;

  /// True if this costs less than [other] to compute (so it should be upgraded).
  bool isWeakerThan(KdfParams other) =>
      memoryKiB < other.memoryKiB ||
      iterations < other.iterations ||
      parallelism < other.parallelism;

  void validate() {
    if (parallelism < 1 || parallelism > _maxParallelism) {
      throw const InvalidVaultFormat('KDF parallelism out of range');
    }
    if (memoryKiB < 8 * parallelism || memoryKiB > _maxMemoryKiB) {
      throw const InvalidVaultFormat('KDF memory out of range');
    }
    if (iterations < 1 || iterations > _maxIterations) {
      throw const InvalidVaultFormat('KDF iterations out of range');
    }
  }

  @override
  List<Object?> get props => [memoryKiB, iterations, parallelism];
}
