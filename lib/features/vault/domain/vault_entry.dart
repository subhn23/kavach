import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/recovery/recovery_codes.dart';

part 'vault_entry.freezed.dart';
part 'vault_entry.g.dart';

enum ExpiryStatus { none, ok, expiringSoon, expired }

/// What an entry stores. Decides which fields the editor shows.
@JsonEnum()
enum EntryType { login, apiKey, encryptionKey, note, totpOnly }

@freezed
abstract class VaultEntry with _$VaultEntry {
  const VaultEntry._();

  const factory VaultEntry({
    required String id,
    required String title,
    required DateTime updatedAt,
    @Default('') String username,
    @Default('') String password,
    @Default('') String url,
    @Default('') String notes,

    /// `otpauth://totp/...` URI; the TOTP secret lives inside it.
    String? totpUri,
    @Default(RecoveryCodes()) RecoveryCodes recoveryCodes,
    DateTime? expiresAt,

    @JsonKey(unknownEnumValue: EntryType.login)
    @Default(EntryType.login)
    EntryType type,
    @Default(<String>[]) List<String> tags,
    @Default(false) bool favorite,

    /// If set, rotating the password pushes expiry out by this many days.
    int? rotationDays,

    /// Where autofill may offer this entry: `android:<package>:<cert sha256>`
    /// for apps (the certificate pins the publisher) and `web:<domain>` for
    /// websites.
    @Default(<String>[]) List<String> autofillTargets,
  }) = _VaultEntry;

  factory VaultEntry.fromJson(Map<String, dynamic> json) =>
      _$VaultEntryFromJson(json);

  ExpiryStatus expiryStatus(DateTime now, {int warnDays = 14}) {
    final e = expiresAt;
    if (e == null) return ExpiryStatus.none;
    if (e.isBefore(now)) return ExpiryStatus.expired;
    if (e.difference(now) <= Duration(days: warnDays)) {
      return ExpiryStatus.expiringSoon;
    }
    return ExpiryStatus.ok;
  }

  VaultEntry rotated({required String newPassword, required DateTime at}) =>
      copyWith(
        password: newPassword,
        updatedAt: at,
        expiresAt: rotationDays == null
            ? expiresAt
            : at.add(Duration(days: rotationDays!)),
      );
}
