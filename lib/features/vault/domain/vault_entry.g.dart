// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'vault_entry.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_VaultEntry _$VaultEntryFromJson(Map<String, dynamic> json) => _VaultEntry(
  id: json['id'] as String,
  title: json['title'] as String,
  updatedAt: DateTime.parse(json['updatedAt'] as String),
  username: json['username'] as String? ?? '',
  password: json['password'] as String? ?? '',
  url: json['url'] as String? ?? '',
  notes: json['notes'] as String? ?? '',
  totpUri: json['totpUri'] as String?,
  recoveryCodes: json['recoveryCodes'] == null
      ? const RecoveryCodes()
      : RecoveryCodes.fromJson(json['recoveryCodes'] as Map<String, dynamic>),
  expiresAt: json['expiresAt'] == null
      ? null
      : DateTime.parse(json['expiresAt'] as String),
  type:
      $enumDecodeNullable(
        _$EntryTypeEnumMap,
        json['type'],
        unknownValue: EntryType.login,
      ) ??
      EntryType.login,
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  favorite: json['favorite'] as bool? ?? false,
  rotationDays: (json['rotationDays'] as num?)?.toInt(),
  autofillTargets:
      (json['autofillTargets'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const <String>[],
);

Map<String, dynamic> _$VaultEntryToJson(_VaultEntry instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'updatedAt': instance.updatedAt.toIso8601String(),
      'username': instance.username,
      'password': instance.password,
      'url': instance.url,
      'notes': instance.notes,
      'totpUri': instance.totpUri,
      'recoveryCodes': instance.recoveryCodes.toJson(),
      'expiresAt': instance.expiresAt?.toIso8601String(),
      'type': _$EntryTypeEnumMap[instance.type]!,
      'tags': instance.tags,
      'favorite': instance.favorite,
      'rotationDays': instance.rotationDays,
      'autofillTargets': instance.autofillTargets,
    };

const _$EntryTypeEnumMap = {
  EntryType.login: 'login',
  EntryType.apiKey: 'apiKey',
  EntryType.encryptionKey: 'encryptionKey',
  EntryType.note: 'note',
  EntryType.totpOnly: 'totpOnly',
};
