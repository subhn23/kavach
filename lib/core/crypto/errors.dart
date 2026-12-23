/// Everything the vault layer can throw. Callers only need to catch this.
sealed class VaultException implements Exception {
  const VaultException(this.message);
  final String message;
  @override
  String toString() => '$runtimeType: $message';
}

/// Not a Kavach vault, or its structure is damaged.
class InvalidVaultFormat extends VaultException {
  const InvalidVaultFormat(super.message);
}

class UnsupportedVaultVersion extends VaultException {
  const UnsupportedVaultVersion(int v) : super('Unsupported vault version $v');
}

/// Authenticated decryption failed. By design a wrong password and a tampered
/// or corrupted file are indistinguishable.
class WrongPasswordOrCorruptVault extends VaultException {
  const WrongPasswordOrCorruptVault()
    : super('Wrong master password, or the vault file is corrupted');
}

class VaultLocked extends VaultException {
  const VaultLocked() : super('The vault is locked');
}

class VaultNotFound extends VaultException {
  const VaultNotFound() : super('No vault exists yet');
}

class VaultAlreadyExists extends VaultException {
  const VaultAlreadyExists() : super('A vault already exists');
}
