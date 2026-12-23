import 'package:freezed_annotation/freezed_annotation.dart';

part 'recovery_codes.freezed.dart';
part 'recovery_codes.g.dart';

@freezed
abstract class RecoveryCode with _$RecoveryCode {
  const factory RecoveryCode({
    required String value,
    @Default(false) bool used,
  }) = _RecoveryCode;

  factory RecoveryCode.fromJson(Map<String, dynamic> json) =>
      _$RecoveryCodeFromJson(json);
}

/// The backup codes a service gives you when enabling 2FA.
@freezed
abstract class RecoveryCodes with _$RecoveryCodes {
  const RecoveryCodes._();

  const factory RecoveryCodes({
    @Default(<RecoveryCode>[]) List<RecoveryCode> codes,
  }) = _RecoveryCodes;

  /// Accepts codes separated by newlines, commas or spaces.
  factory RecoveryCodes.parse(String raw) {
    final seen = <String>{};
    final codes = raw
        .split(RegExp(r'[\n\r,\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty && seen.add(s))
        .map((s) => RecoveryCode(value: s))
        .toList();
    return RecoveryCodes(codes: codes);
  }

  factory RecoveryCodes.fromJson(Map<String, dynamic> json) =>
      _$RecoveryCodesFromJson(json);

  int get used => codes.where((c) => c.used).length;
  int get remaining => codes.length - used;
  bool get isLow => remaining <= 2;

  RecoveryCodes markUsed(String value) {
    if (!codes.any((c) => c.value == value)) {
      throw ArgumentError.value(value, 'value', 'unknown recovery code');
    }
    return RecoveryCodes(
      codes: [
        for (final c in codes) c.value == value ? c.copyWith(used: true) : c,
      ],
    );
  }

  String exportRemaining() =>
      codes.where((c) => !c.used).map((c) => c.value).join('\n');
}
