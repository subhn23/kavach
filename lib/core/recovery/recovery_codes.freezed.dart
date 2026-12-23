// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'recovery_codes.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RecoveryCode {

 String get value; bool get used;
/// Create a copy of RecoveryCode
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecoveryCodeCopyWith<RecoveryCode> get copyWith => _$RecoveryCodeCopyWithImpl<RecoveryCode>(this as RecoveryCode, _$identity);

  /// Serializes this RecoveryCode to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RecoveryCode;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecoveryCode&&(identical(other.value, _this.value) || other.value == _this.value)&&(identical(other.used, _this.used) || other.used == _this.used));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RecoveryCode;
  return Object.hash(runtimeType,_this.value,_this.used);
}

@override
String toString() {
  final _this = this as RecoveryCode;
  return 'RecoveryCode(value: ${_this.value}, used: ${_this.used})';
}


}

/// @nodoc
abstract mixin class $RecoveryCodeCopyWith<$Res>  {
  factory $RecoveryCodeCopyWith(RecoveryCode value, $Res Function(RecoveryCode) _then) = _$RecoveryCodeCopyWithImpl;
@useResult
$Res call({
 String value, bool used
});




}
/// @nodoc
class _$RecoveryCodeCopyWithImpl<$Res>
    implements $RecoveryCodeCopyWith<$Res> {
  _$RecoveryCodeCopyWithImpl(this._self, this._then);

  final RecoveryCode _self;
  final $Res Function(RecoveryCode) _then;

/// Create a copy of RecoveryCode
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? value = null,Object? used = null,}) {
  return _then(RecoveryCode(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,used: null == used ? _self.used : used // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RecoveryCode].
extension RecoveryCodePatterns on RecoveryCode {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecoveryCode value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecoveryCode() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecoveryCode value)  $default,){
final _that = this;
switch (_that) {
case _RecoveryCode():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecoveryCode value)?  $default,){
final _that = this;
switch (_that) {
case _RecoveryCode() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String value,  bool used)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecoveryCode() when $default != null:
return $default(_that.value,_that.used);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String value,  bool used)  $default,) {final _that = this;
switch (_that) {
case _RecoveryCode():
return $default(_that.value,_that.used);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String value,  bool used)?  $default,) {final _that = this;
switch (_that) {
case _RecoveryCode() when $default != null:
return $default(_that.value,_that.used);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecoveryCode implements RecoveryCode {
  const _RecoveryCode({required this.value, this.used = false});
  factory _RecoveryCode.fromJson(Map<String, dynamic> json) => _$RecoveryCodeFromJson(json);

@override final  String value;
@override@JsonKey() final  bool used;

/// Create a copy of RecoveryCode
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecoveryCodeCopyWith<_RecoveryCode> get copyWith => __$RecoveryCodeCopyWithImpl<_RecoveryCode>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecoveryCodeToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecoveryCode&&(identical(other.value, value) || other.value == value)&&(identical(other.used, used) || other.used == used));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,value,used);
}

@override
String toString() {
    return 'RecoveryCode(value: $value, used: $used)';
}


}

/// @nodoc
abstract mixin class _$RecoveryCodeCopyWith<$Res> implements $RecoveryCodeCopyWith<$Res> {
  factory _$RecoveryCodeCopyWith(_RecoveryCode value, $Res Function(_RecoveryCode) _then) = __$RecoveryCodeCopyWithImpl;
@override @useResult
$Res call({
 String value, bool used
});




}
/// @nodoc
class __$RecoveryCodeCopyWithImpl<$Res>
    implements _$RecoveryCodeCopyWith<$Res> {
  __$RecoveryCodeCopyWithImpl(this._self, this._then);

  final _RecoveryCode _self;
  final $Res Function(_RecoveryCode) _then;

/// Create a copy of RecoveryCode
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? value = null,Object? used = null,}) {
  return _then(_RecoveryCode(
value: null == value ? _self.value : value // ignore: cast_nullable_to_non_nullable
as String,used: null == used ? _self.used : used // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$RecoveryCodes {

 List<RecoveryCode> get codes;
/// Create a copy of RecoveryCodes
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RecoveryCodesCopyWith<RecoveryCodes> get copyWith => _$RecoveryCodesCopyWithImpl<RecoveryCodes>(this as RecoveryCodes, _$identity);

  /// Serializes this RecoveryCodes to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RecoveryCodes;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RecoveryCodes&&const DeepCollectionEquality().equals(other.codes, _this.codes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RecoveryCodes;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.codes));
}

@override
String toString() {
  final _this = this as RecoveryCodes;
  return 'RecoveryCodes(codes: ${_this.codes})';
}


}

/// @nodoc
abstract mixin class $RecoveryCodesCopyWith<$Res>  {
  factory $RecoveryCodesCopyWith(RecoveryCodes value, $Res Function(RecoveryCodes) _then) = _$RecoveryCodesCopyWithImpl;
@useResult
$Res call({
 List<RecoveryCode> codes
});




}
/// @nodoc
class _$RecoveryCodesCopyWithImpl<$Res>
    implements $RecoveryCodesCopyWith<$Res> {
  _$RecoveryCodesCopyWithImpl(this._self, this._then);

  final RecoveryCodes _self;
  final $Res Function(RecoveryCodes) _then;

/// Create a copy of RecoveryCodes
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? codes = null,}) {
  return _then(RecoveryCodes(
codes: null == codes ? _self.codes : codes // ignore: cast_nullable_to_non_nullable
as List<RecoveryCode>,
  ));
}

}


/// Adds pattern-matching-related methods to [RecoveryCodes].
extension RecoveryCodesPatterns on RecoveryCodes {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RecoveryCodes value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RecoveryCodes() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RecoveryCodes value)  $default,){
final _that = this;
switch (_that) {
case _RecoveryCodes():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RecoveryCodes value)?  $default,){
final _that = this;
switch (_that) {
case _RecoveryCodes() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<RecoveryCode> codes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RecoveryCodes() when $default != null:
return $default(_that.codes);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<RecoveryCode> codes)  $default,) {final _that = this;
switch (_that) {
case _RecoveryCodes():
return $default(_that.codes);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<RecoveryCode> codes)?  $default,) {final _that = this;
switch (_that) {
case _RecoveryCodes() when $default != null:
return $default(_that.codes);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RecoveryCodes extends RecoveryCodes {
  const _RecoveryCodes({ List<RecoveryCode> codes = const <RecoveryCode>[]}): _codes = codes,super._();
  factory _RecoveryCodes.fromJson(Map<String, dynamic> json) => _$RecoveryCodesFromJson(json);

 final  List<RecoveryCode> _codes;
@override@JsonKey() List<RecoveryCode> get codes {
  if (_codes is EqualUnmodifiableListView) return _codes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_codes);
}


/// Create a copy of RecoveryCodes
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RecoveryCodesCopyWith<_RecoveryCodes> get copyWith => __$RecoveryCodesCopyWithImpl<_RecoveryCodes>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RecoveryCodesToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RecoveryCodes&&const DeepCollectionEquality().equals(other.codes, _codes));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_codes));
}

@override
String toString() {
    return 'RecoveryCodes(codes: $codes)';
}


}

/// @nodoc
abstract mixin class _$RecoveryCodesCopyWith<$Res> implements $RecoveryCodesCopyWith<$Res> {
  factory _$RecoveryCodesCopyWith(_RecoveryCodes value, $Res Function(_RecoveryCodes) _then) = __$RecoveryCodesCopyWithImpl;
@override @useResult
$Res call({
 List<RecoveryCode> codes
});




}
/// @nodoc
class __$RecoveryCodesCopyWithImpl<$Res>
    implements _$RecoveryCodesCopyWith<$Res> {
  __$RecoveryCodesCopyWithImpl(this._self, this._then);

  final _RecoveryCodes _self;
  final $Res Function(_RecoveryCodes) _then;

/// Create a copy of RecoveryCodes
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? codes = null,}) {
  return _then(_RecoveryCodes(
codes: null == codes ? _self._codes : codes // ignore: cast_nullable_to_non_nullable
as List<RecoveryCode>,
  ));
}


}

// dart format on
