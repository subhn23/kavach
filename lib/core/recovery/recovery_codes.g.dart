// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recovery_codes.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RecoveryCode _$RecoveryCodeFromJson(Map<String, dynamic> json) =>
    _RecoveryCode(
      value: json['value'] as String,
      used: json['used'] as bool? ?? false,
    );

Map<String, dynamic> _$RecoveryCodeToJson(_RecoveryCode instance) =>
    <String, dynamic>{'value': instance.value, 'used': instance.used};

_RecoveryCodes _$RecoveryCodesFromJson(Map<String, dynamic> json) =>
    _RecoveryCodes(
      codes:
          (json['codes'] as List<dynamic>?)
              ?.map((e) => RecoveryCode.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const <RecoveryCode>[],
    );

Map<String, dynamic> _$RecoveryCodesToJson(_RecoveryCodes instance) =>
    <String, dynamic>{'codes': instance.codes.map((e) => e.toJson()).toList()};
