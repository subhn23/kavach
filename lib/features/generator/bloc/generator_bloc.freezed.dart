// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'generator_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$GeneratorEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is GeneratorEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'GeneratorEvent()';
}


}

/// @nodoc
class $GeneratorEventCopyWith<$Res>  {
$GeneratorEventCopyWith(GeneratorEvent _, $Res Function(GeneratorEvent) __);
}


/// Adds pattern-matching-related methods to [GeneratorEvent].
extension GeneratorEventPatterns on GeneratorEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _Generated value)?  generated,TResult Function( _OptionsChanged value)?  optionsChanged,TResult Function( _ModeChanged value)?  modeChanged,TResult Function( _PassphraseOptionsChanged value)?  passphraseOptionsChanged,TResult Function( _HistoryCleared value)?  historyCleared,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Generated() when generated != null:
return generated(_that);case _OptionsChanged() when optionsChanged != null:
return optionsChanged(_that);case _ModeChanged() when modeChanged != null:
return modeChanged(_that);case _PassphraseOptionsChanged() when passphraseOptionsChanged != null:
return passphraseOptionsChanged(_that);case _HistoryCleared() when historyCleared != null:
return historyCleared(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _Generated value)  generated,required TResult Function( _OptionsChanged value)  optionsChanged,required TResult Function( _ModeChanged value)  modeChanged,required TResult Function( _PassphraseOptionsChanged value)  passphraseOptionsChanged,required TResult Function( _HistoryCleared value)  historyCleared,}){
final _that = this;
switch (_that) {
case _Generated():
return generated(_that);case _OptionsChanged():
return optionsChanged(_that);case _ModeChanged():
return modeChanged(_that);case _PassphraseOptionsChanged():
return passphraseOptionsChanged(_that);case _HistoryCleared():
return historyCleared(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _Generated value)?  generated,TResult? Function( _OptionsChanged value)?  optionsChanged,TResult? Function( _ModeChanged value)?  modeChanged,TResult? Function( _PassphraseOptionsChanged value)?  passphraseOptionsChanged,TResult? Function( _HistoryCleared value)?  historyCleared,}){
final _that = this;
switch (_that) {
case _Generated() when generated != null:
return generated(_that);case _OptionsChanged() when optionsChanged != null:
return optionsChanged(_that);case _ModeChanged() when modeChanged != null:
return modeChanged(_that);case _PassphraseOptionsChanged() when passphraseOptionsChanged != null:
return passphraseOptionsChanged(_that);case _HistoryCleared() when historyCleared != null:
return historyCleared(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  generated,TResult Function( PasswordOptions options)?  optionsChanged,TResult Function( GeneratorMode mode)?  modeChanged,TResult Function( PassphraseOptions options)?  passphraseOptionsChanged,TResult Function()?  historyCleared,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Generated() when generated != null:
return generated();case _OptionsChanged() when optionsChanged != null:
return optionsChanged(_that.options);case _ModeChanged() when modeChanged != null:
return modeChanged(_that.mode);case _PassphraseOptionsChanged() when passphraseOptionsChanged != null:
return passphraseOptionsChanged(_that.options);case _HistoryCleared() when historyCleared != null:
return historyCleared();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  generated,required TResult Function( PasswordOptions options)  optionsChanged,required TResult Function( GeneratorMode mode)  modeChanged,required TResult Function( PassphraseOptions options)  passphraseOptionsChanged,required TResult Function()  historyCleared,}) {final _that = this;
switch (_that) {
case _Generated():
return generated();case _OptionsChanged():
return optionsChanged(_that.options);case _ModeChanged():
return modeChanged(_that.mode);case _PassphraseOptionsChanged():
return passphraseOptionsChanged(_that.options);case _HistoryCleared():
return historyCleared();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  generated,TResult? Function( PasswordOptions options)?  optionsChanged,TResult? Function( GeneratorMode mode)?  modeChanged,TResult? Function( PassphraseOptions options)?  passphraseOptionsChanged,TResult? Function()?  historyCleared,}) {final _that = this;
switch (_that) {
case _Generated() when generated != null:
return generated();case _OptionsChanged() when optionsChanged != null:
return optionsChanged(_that.options);case _ModeChanged() when modeChanged != null:
return modeChanged(_that.mode);case _PassphraseOptionsChanged() when passphraseOptionsChanged != null:
return passphraseOptionsChanged(_that.options);case _HistoryCleared() when historyCleared != null:
return historyCleared();case _:
  return null;

}
}

}

/// @nodoc


class _Generated implements GeneratorEvent {
  const _Generated();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Generated);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'GeneratorEvent.generated()';
}


}




/// @nodoc


class _OptionsChanged implements GeneratorEvent {
  const _OptionsChanged(this.options);
  

 final  PasswordOptions options;

/// Create a copy of GeneratorEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OptionsChangedCopyWith<_OptionsChanged> get copyWith => __$OptionsChangedCopyWithImpl<_OptionsChanged>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _OptionsChanged&&(identical(other.options, options) || other.options == options));
}


@override
int get hashCode {
    return Object.hash(runtimeType,options);
}

@override
String toString() {
    return 'GeneratorEvent.optionsChanged(options: $options)';
}


}

/// @nodoc
abstract mixin class _$OptionsChangedCopyWith<$Res> implements $GeneratorEventCopyWith<$Res> {
  factory _$OptionsChangedCopyWith(_OptionsChanged value, $Res Function(_OptionsChanged) _then) = __$OptionsChangedCopyWithImpl;
@useResult
$Res call({
 PasswordOptions options
});




}
/// @nodoc
class __$OptionsChangedCopyWithImpl<$Res>
    implements _$OptionsChangedCopyWith<$Res> {
  __$OptionsChangedCopyWithImpl(this._self, this._then);

  final _OptionsChanged _self;
  final $Res Function(_OptionsChanged) _then;

/// Create a copy of GeneratorEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? options = null,}) {
  return _then(_OptionsChanged(
null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as PasswordOptions,
  ));
}


}

/// @nodoc


class _ModeChanged implements GeneratorEvent {
  const _ModeChanged(this.mode);
  

 final  GeneratorMode mode;

/// Create a copy of GeneratorEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ModeChangedCopyWith<_ModeChanged> get copyWith => __$ModeChangedCopyWithImpl<_ModeChanged>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ModeChanged&&(identical(other.mode, mode) || other.mode == mode));
}


@override
int get hashCode {
    return Object.hash(runtimeType,mode);
}

@override
String toString() {
    return 'GeneratorEvent.modeChanged(mode: $mode)';
}


}

/// @nodoc
abstract mixin class _$ModeChangedCopyWith<$Res> implements $GeneratorEventCopyWith<$Res> {
  factory _$ModeChangedCopyWith(_ModeChanged value, $Res Function(_ModeChanged) _then) = __$ModeChangedCopyWithImpl;
@useResult
$Res call({
 GeneratorMode mode
});




}
/// @nodoc
class __$ModeChangedCopyWithImpl<$Res>
    implements _$ModeChangedCopyWith<$Res> {
  __$ModeChangedCopyWithImpl(this._self, this._then);

  final _ModeChanged _self;
  final $Res Function(_ModeChanged) _then;

/// Create a copy of GeneratorEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? mode = null,}) {
  return _then(_ModeChanged(
null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as GeneratorMode,
  ));
}


}

/// @nodoc


class _PassphraseOptionsChanged implements GeneratorEvent {
  const _PassphraseOptionsChanged(this.options);
  

 final  PassphraseOptions options;

/// Create a copy of GeneratorEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PassphraseOptionsChangedCopyWith<_PassphraseOptionsChanged> get copyWith => __$PassphraseOptionsChangedCopyWithImpl<_PassphraseOptionsChanged>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PassphraseOptionsChanged&&(identical(other.options, options) || other.options == options));
}


@override
int get hashCode {
    return Object.hash(runtimeType,options);
}

@override
String toString() {
    return 'GeneratorEvent.passphraseOptionsChanged(options: $options)';
}


}

/// @nodoc
abstract mixin class _$PassphraseOptionsChangedCopyWith<$Res> implements $GeneratorEventCopyWith<$Res> {
  factory _$PassphraseOptionsChangedCopyWith(_PassphraseOptionsChanged value, $Res Function(_PassphraseOptionsChanged) _then) = __$PassphraseOptionsChangedCopyWithImpl;
@useResult
$Res call({
 PassphraseOptions options
});




}
/// @nodoc
class __$PassphraseOptionsChangedCopyWithImpl<$Res>
    implements _$PassphraseOptionsChangedCopyWith<$Res> {
  __$PassphraseOptionsChangedCopyWithImpl(this._self, this._then);

  final _PassphraseOptionsChanged _self;
  final $Res Function(_PassphraseOptionsChanged) _then;

/// Create a copy of GeneratorEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? options = null,}) {
  return _then(_PassphraseOptionsChanged(
null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as PassphraseOptions,
  ));
}


}

/// @nodoc


class _HistoryCleared implements GeneratorEvent {
  const _HistoryCleared();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _HistoryCleared);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'GeneratorEvent.historyCleared()';
}


}




/// @nodoc
mixin _$GeneratorState {

 PasswordOptions get options; GeneratorMode get mode; PassphraseOptions get passphrase;/// Earlier results from this session only; never persisted.
 List<String> get history; String get password; double get entropyBits; String? get error;
/// Create a copy of GeneratorState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GeneratorStateCopyWith<GeneratorState> get copyWith => _$GeneratorStateCopyWithImpl<GeneratorState>(this as GeneratorState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as GeneratorState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GeneratorState&&(identical(other.options, _this.options) || other.options == _this.options)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.passphrase, _this.passphrase) || other.passphrase == _this.passphrase)&&const DeepCollectionEquality().equals(other.history, _this.history)&&(identical(other.password, _this.password) || other.password == _this.password)&&(identical(other.entropyBits, _this.entropyBits) || other.entropyBits == _this.entropyBits)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as GeneratorState;
  return Object.hash(runtimeType,_this.options,_this.mode,_this.passphrase,const DeepCollectionEquality().hash(_this.history),_this.password,_this.entropyBits,_this.error);
}

@override
String toString() {
  final _this = this as GeneratorState;
  return 'GeneratorState(options: ${_this.options}, mode: ${_this.mode}, passphrase: ${_this.passphrase}, history: ${_this.history}, password: ${_this.password}, entropyBits: ${_this.entropyBits}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $GeneratorStateCopyWith<$Res>  {
  factory $GeneratorStateCopyWith(GeneratorState value, $Res Function(GeneratorState) _then) = _$GeneratorStateCopyWithImpl;
@useResult
$Res call({
 PasswordOptions options, GeneratorMode mode, PassphraseOptions passphrase, List<String> history, String password, double entropyBits, String? error
});




}
/// @nodoc
class _$GeneratorStateCopyWithImpl<$Res>
    implements $GeneratorStateCopyWith<$Res> {
  _$GeneratorStateCopyWithImpl(this._self, this._then);

  final GeneratorState _self;
  final $Res Function(GeneratorState) _then;

/// Create a copy of GeneratorState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? options = null,Object? mode = null,Object? passphrase = null,Object? history = null,Object? password = null,Object? entropyBits = null,Object? error = freezed,}) {
  return _then(GeneratorState(
options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as PasswordOptions,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as GeneratorMode,passphrase: null == passphrase ? _self.passphrase : passphrase // ignore: cast_nullable_to_non_nullable
as PassphraseOptions,history: null == history ? _self.history : history // ignore: cast_nullable_to_non_nullable
as List<String>,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,entropyBits: null == entropyBits ? _self.entropyBits : entropyBits // ignore: cast_nullable_to_non_nullable
as double,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GeneratorState].
extension GeneratorStatePatterns on GeneratorState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GeneratorState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GeneratorState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GeneratorState value)  $default,){
final _that = this;
switch (_that) {
case _GeneratorState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GeneratorState value)?  $default,){
final _that = this;
switch (_that) {
case _GeneratorState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PasswordOptions options,  GeneratorMode mode,  PassphraseOptions passphrase,  List<String> history,  String password,  double entropyBits,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GeneratorState() when $default != null:
return $default(_that.options,_that.mode,_that.passphrase,_that.history,_that.password,_that.entropyBits,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PasswordOptions options,  GeneratorMode mode,  PassphraseOptions passphrase,  List<String> history,  String password,  double entropyBits,  String? error)  $default,) {final _that = this;
switch (_that) {
case _GeneratorState():
return $default(_that.options,_that.mode,_that.passphrase,_that.history,_that.password,_that.entropyBits,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PasswordOptions options,  GeneratorMode mode,  PassphraseOptions passphrase,  List<String> history,  String password,  double entropyBits,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _GeneratorState() when $default != null:
return $default(_that.options,_that.mode,_that.passphrase,_that.history,_that.password,_that.entropyBits,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _GeneratorState implements GeneratorState {
  const _GeneratorState({this.options = const PasswordOptions(), this.mode = GeneratorMode.password, this.passphrase = const PassphraseOptions(),  List<String> history = const <String>[], this.password = '', this.entropyBits = 0, this.error}): _history = history;
  

@override@JsonKey() final  PasswordOptions options;
@override@JsonKey() final  GeneratorMode mode;
@override@JsonKey() final  PassphraseOptions passphrase;
/// Earlier results from this session only; never persisted.
 final  List<String> _history;
/// Earlier results from this session only; never persisted.
@override@JsonKey() List<String> get history {
  if (_history is EqualUnmodifiableListView) return _history;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_history);
}

@override@JsonKey() final  String password;
@override@JsonKey() final  double entropyBits;
@override final  String? error;

/// Create a copy of GeneratorState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GeneratorStateCopyWith<_GeneratorState> get copyWith => __$GeneratorStateCopyWithImpl<_GeneratorState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GeneratorState&&(identical(other.options, options) || other.options == options)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.passphrase, passphrase) || other.passphrase == passphrase)&&const DeepCollectionEquality().equals(other.history, _history)&&(identical(other.password, password) || other.password == password)&&(identical(other.entropyBits, entropyBits) || other.entropyBits == entropyBits)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,options,mode,passphrase,const DeepCollectionEquality().hash(_history),password,entropyBits,error);
}

@override
String toString() {
    return 'GeneratorState(options: $options, mode: $mode, passphrase: $passphrase, history: $history, password: $password, entropyBits: $entropyBits, error: $error)';
}


}

/// @nodoc
abstract mixin class _$GeneratorStateCopyWith<$Res> implements $GeneratorStateCopyWith<$Res> {
  factory _$GeneratorStateCopyWith(_GeneratorState value, $Res Function(_GeneratorState) _then) = __$GeneratorStateCopyWithImpl;
@override @useResult
$Res call({
 PasswordOptions options, GeneratorMode mode, PassphraseOptions passphrase, List<String> history, String password, double entropyBits, String? error
});




}
/// @nodoc
class __$GeneratorStateCopyWithImpl<$Res>
    implements _$GeneratorStateCopyWith<$Res> {
  __$GeneratorStateCopyWithImpl(this._self, this._then);

  final _GeneratorState _self;
  final $Res Function(_GeneratorState) _then;

/// Create a copy of GeneratorState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? options = null,Object? mode = null,Object? passphrase = null,Object? history = null,Object? password = null,Object? entropyBits = null,Object? error = freezed,}) {
  return _then(_GeneratorState(
options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as PasswordOptions,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as GeneratorMode,passphrase: null == passphrase ? _self.passphrase : passphrase // ignore: cast_nullable_to_non_nullable
as PassphraseOptions,history: null == history ? _self._history : history // ignore: cast_nullable_to_non_nullable
as List<String>,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,entropyBits: null == entropyBits ? _self.entropyBits : entropyBits // ignore: cast_nullable_to_non_nullable
as double,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
