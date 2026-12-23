import '../../core/crypto/kdf_params.dart';

/// A printable emergency sheet. It never contains the master password: Kavach
/// cannot recover it, so the sheet tells the owner where to keep it instead.
abstract final class RecoveryKit {
  static String text({
    required DateTime now,
    required KdfParams kdf,
    required String vaultPath,
    required int entryCount,
  }) =>
      '''
KAVACH RECOVERY KIT
Created ${now.toUtc().toIso8601String().substring(0, 10)}

Keep this sheet somewhere safe and separate from your devices
(for example a locked drawer or a safe). Anyone who has this sheet AND your
master password can open your vault.

WHAT YOU NEED TO RECOVER YOUR VAULT
  1. Your master password. It is NOT written here and Kavach cannot reset it.
     If you forget it, the vault cannot be opened by anyone.
  2. A copy of your vault file ("vault.kvch") or an encrypted backup.
  3. The Kavach app (open source, MIT licence).

YOUR VAULT
  Entries when this sheet was made: $entryCount
  File location: $vaultPath
  Encryption: XChaCha20-Poly1305, key from Argon2id
  Key derivation: ${kdf.memoryKiB ~/ 1024} MiB memory, ${kdf.iterations} passes, ${kdf.parallelism} lane(s)

MASTER PASSWORD HINT (write only a hint you alone understand, never the password)
  ____________________________________________________________

WHERE MY BACKUPS ARE
  ____________________________________________________________

PEOPLE I TRUST TO HELP (name and phone)
  ____________________________________________________________

CHECKLIST
  [ ] I can unlock my vault from memory
  [ ] I have a recent backup on a second device
  [ ] I know where this sheet is kept
''';
}
