// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'session_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SessionEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SessionEvent()';
}


}

/// @nodoc
class $SessionEventCopyWith<$Res>  {
$SessionEventCopyWith(SessionEvent _, $Res Function(SessionEvent) __);
}


/// Adds pattern-matching-related methods to [SessionEvent].
extension SessionEventPatterns on SessionEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _Started value)?  started,TResult Function( _Create value)?  createRequested,TResult Function( _Unlock value)?  unlockRequested,TResult Function( _RestoreBackup value)?  restoreBackupRequested,TResult Function( _Lock value)?  lockRequested,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Started() when started != null:
return started(_that);case _Create() when createRequested != null:
return createRequested(_that);case _Unlock() when unlockRequested != null:
return unlockRequested(_that);case _RestoreBackup() when restoreBackupRequested != null:
return restoreBackupRequested(_that);case _Lock() when lockRequested != null:
return lockRequested(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _Started value)  started,required TResult Function( _Create value)  createRequested,required TResult Function( _Unlock value)  unlockRequested,required TResult Function( _RestoreBackup value)  restoreBackupRequested,required TResult Function( _Lock value)  lockRequested,}){
final _that = this;
switch (_that) {
case _Started():
return started(_that);case _Create():
return createRequested(_that);case _Unlock():
return unlockRequested(_that);case _RestoreBackup():
return restoreBackupRequested(_that);case _Lock():
return lockRequested(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _Started value)?  started,TResult? Function( _Create value)?  createRequested,TResult? Function( _Unlock value)?  unlockRequested,TResult? Function( _RestoreBackup value)?  restoreBackupRequested,TResult? Function( _Lock value)?  lockRequested,}){
final _that = this;
switch (_that) {
case _Started() when started != null:
return started(_that);case _Create() when createRequested != null:
return createRequested(_that);case _Unlock() when unlockRequested != null:
return unlockRequested(_that);case _RestoreBackup() when restoreBackupRequested != null:
return restoreBackupRequested(_that);case _Lock() when lockRequested != null:
return lockRequested(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function( String password)?  createRequested,TResult Function( String password)?  unlockRequested,TResult Function( String password)?  restoreBackupRequested,TResult Function( bool byUser)?  lockRequested,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Started() when started != null:
return started();case _Create() when createRequested != null:
return createRequested(_that.password);case _Unlock() when unlockRequested != null:
return unlockRequested(_that.password);case _RestoreBackup() when restoreBackupRequested != null:
return restoreBackupRequested(_that.password);case _Lock() when lockRequested != null:
return lockRequested(_that.byUser);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function( String password)  createRequested,required TResult Function( String password)  unlockRequested,required TResult Function( String password)  restoreBackupRequested,required TResult Function( bool byUser)  lockRequested,}) {final _that = this;
switch (_that) {
case _Started():
return started();case _Create():
return createRequested(_that.password);case _Unlock():
return unlockRequested(_that.password);case _RestoreBackup():
return restoreBackupRequested(_that.password);case _Lock():
return lockRequested(_that.byUser);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function( String password)?  createRequested,TResult? Function( String password)?  unlockRequested,TResult? Function( String password)?  restoreBackupRequested,TResult? Function( bool byUser)?  lockRequested,}) {final _that = this;
switch (_that) {
case _Started() when started != null:
return started();case _Create() when createRequested != null:
return createRequested(_that.password);case _Unlock() when unlockRequested != null:
return unlockRequested(_that.password);case _RestoreBackup() when restoreBackupRequested != null:
return restoreBackupRequested(_that.password);case _Lock() when lockRequested != null:
return lockRequested(_that.byUser);case _:
  return null;

}
}

}

/// @nodoc


class _Started implements SessionEvent {
  const _Started();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Started);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SessionEvent.started()';
}


}




/// @nodoc


class _Create implements SessionEvent {
  const _Create(this.password);
  

 final  String password;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CreateCopyWith<_Create> get copyWith => __$CreateCopyWithImpl<_Create>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Create&&(identical(other.password, password) || other.password == password));
}


@override
int get hashCode {
    return Object.hash(runtimeType,password);
}

@override
String toString() {
    return 'SessionEvent.createRequested(password: $password)';
}


}

/// @nodoc
abstract mixin class _$CreateCopyWith<$Res> implements $SessionEventCopyWith<$Res> {
  factory _$CreateCopyWith(_Create value, $Res Function(_Create) _then) = __$CreateCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class __$CreateCopyWithImpl<$Res>
    implements _$CreateCopyWith<$Res> {
  __$CreateCopyWithImpl(this._self, this._then);

  final _Create _self;
  final $Res Function(_Create) _then;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(_Create(
null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _Unlock implements SessionEvent {
  const _Unlock(this.password);
  

 final  String password;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UnlockCopyWith<_Unlock> get copyWith => __$UnlockCopyWithImpl<_Unlock>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Unlock&&(identical(other.password, password) || other.password == password));
}


@override
int get hashCode {
    return Object.hash(runtimeType,password);
}

@override
String toString() {
    return 'SessionEvent.unlockRequested(password: $password)';
}


}

/// @nodoc
abstract mixin class _$UnlockCopyWith<$Res> implements $SessionEventCopyWith<$Res> {
  factory _$UnlockCopyWith(_Unlock value, $Res Function(_Unlock) _then) = __$UnlockCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class __$UnlockCopyWithImpl<$Res>
    implements _$UnlockCopyWith<$Res> {
  __$UnlockCopyWithImpl(this._self, this._then);

  final _Unlock _self;
  final $Res Function(_Unlock) _then;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(_Unlock(
null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _RestoreBackup implements SessionEvent {
  const _RestoreBackup(this.password);
  

 final  String password;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RestoreBackupCopyWith<_RestoreBackup> get copyWith => __$RestoreBackupCopyWithImpl<_RestoreBackup>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RestoreBackup&&(identical(other.password, password) || other.password == password));
}


@override
int get hashCode {
    return Object.hash(runtimeType,password);
}

@override
String toString() {
    return 'SessionEvent.restoreBackupRequested(password: $password)';
}


}

/// @nodoc
abstract mixin class _$RestoreBackupCopyWith<$Res> implements $SessionEventCopyWith<$Res> {
  factory _$RestoreBackupCopyWith(_RestoreBackup value, $Res Function(_RestoreBackup) _then) = __$RestoreBackupCopyWithImpl;
@useResult
$Res call({
 String password
});




}
/// @nodoc
class __$RestoreBackupCopyWithImpl<$Res>
    implements _$RestoreBackupCopyWith<$Res> {
  __$RestoreBackupCopyWithImpl(this._self, this._then);

  final _RestoreBackup _self;
  final $Res Function(_RestoreBackup) _then;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? password = null,}) {
  return _then(_RestoreBackup(
null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _Lock implements SessionEvent {
  const _Lock({this.byUser = false});
  

@JsonKey() final  bool byUser;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LockCopyWith<_Lock> get copyWith => __$LockCopyWithImpl<_Lock>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Lock&&(identical(other.byUser, byUser) || other.byUser == byUser));
}


@override
int get hashCode {
    return Object.hash(runtimeType,byUser);
}

@override
String toString() {
    return 'SessionEvent.lockRequested(byUser: $byUser)';
}


}

/// @nodoc
abstract mixin class _$LockCopyWith<$Res> implements $SessionEventCopyWith<$Res> {
  factory _$LockCopyWith(_Lock value, $Res Function(_Lock) _then) = __$LockCopyWithImpl;
@useResult
$Res call({
 bool byUser
});




}
/// @nodoc
class __$LockCopyWithImpl<$Res>
    implements _$LockCopyWith<$Res> {
  __$LockCopyWithImpl(this._self, this._then);

  final _Lock _self;
  final $Res Function(_Lock) _then;

/// Create a copy of SessionEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? byUser = null,}) {
  return _then(_Lock(
byUser: null == byUser ? _self.byUser : byUser // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$SessionState {

 SessionStatus get status; bool get busy; SessionError? get error; int get failedAttempts;/// True when the vault file is damaged but a previous copy exists.
 bool get backupAvailable;/// The user pressed Lock, so do not prompt to unlock straight away.
 bool get lockedByUser;
/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionStateCopyWith<SessionState> get copyWith => _$SessionStateCopyWithImpl<SessionState>(this as SessionState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as SessionState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionState&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.busy, _this.busy) || other.busy == _this.busy)&&(identical(other.error, _this.error) || other.error == _this.error)&&(identical(other.failedAttempts, _this.failedAttempts) || other.failedAttempts == _this.failedAttempts)&&(identical(other.backupAvailable, _this.backupAvailable) || other.backupAvailable == _this.backupAvailable)&&(identical(other.lockedByUser, _this.lockedByUser) || other.lockedByUser == _this.lockedByUser));
}


@override
int get hashCode {
  final _this = this as SessionState;
  return Object.hash(runtimeType,_this.status,_this.busy,_this.error,_this.failedAttempts,_this.backupAvailable,_this.lockedByUser);
}

@override
String toString() {
  final _this = this as SessionState;
  return 'SessionState(status: ${_this.status}, busy: ${_this.busy}, error: ${_this.error}, failedAttempts: ${_this.failedAttempts}, backupAvailable: ${_this.backupAvailable}, lockedByUser: ${_this.lockedByUser})';
}


}

/// @nodoc
abstract mixin class $SessionStateCopyWith<$Res>  {
  factory $SessionStateCopyWith(SessionState value, $Res Function(SessionState) _then) = _$SessionStateCopyWithImpl;
@useResult
$Res call({
 SessionStatus status, bool busy, SessionError? error, int failedAttempts, bool backupAvailable, bool lockedByUser
});




}
/// @nodoc
class _$SessionStateCopyWithImpl<$Res>
    implements $SessionStateCopyWith<$Res> {
  _$SessionStateCopyWithImpl(this._self, this._then);

  final SessionState _self;
  final $Res Function(SessionState) _then;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? busy = null,Object? error = freezed,Object? failedAttempts = null,Object? backupAvailable = null,Object? lockedByUser = null,}) {
  return _then(SessionState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SessionStatus,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as SessionError?,failedAttempts: null == failedAttempts ? _self.failedAttempts : failedAttempts // ignore: cast_nullable_to_non_nullable
as int,backupAvailable: null == backupAvailable ? _self.backupAvailable : backupAvailable // ignore: cast_nullable_to_non_nullable
as bool,lockedByUser: null == lockedByUser ? _self.lockedByUser : lockedByUser // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SessionState].
extension SessionStatePatterns on SessionState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SessionState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SessionState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SessionState value)  $default,){
final _that = this;
switch (_that) {
case _SessionState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SessionState value)?  $default,){
final _that = this;
switch (_that) {
case _SessionState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SessionStatus status,  bool busy,  SessionError? error,  int failedAttempts,  bool backupAvailable,  bool lockedByUser)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SessionState() when $default != null:
return $default(_that.status,_that.busy,_that.error,_that.failedAttempts,_that.backupAvailable,_that.lockedByUser);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SessionStatus status,  bool busy,  SessionError? error,  int failedAttempts,  bool backupAvailable,  bool lockedByUser)  $default,) {final _that = this;
switch (_that) {
case _SessionState():
return $default(_that.status,_that.busy,_that.error,_that.failedAttempts,_that.backupAvailable,_that.lockedByUser);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SessionStatus status,  bool busy,  SessionError? error,  int failedAttempts,  bool backupAvailable,  bool lockedByUser)?  $default,) {final _that = this;
switch (_that) {
case _SessionState() when $default != null:
return $default(_that.status,_that.busy,_that.error,_that.failedAttempts,_that.backupAvailable,_that.lockedByUser);case _:
  return null;

}
}

}

/// @nodoc


class _SessionState implements SessionState {
  const _SessionState({this.status = SessionStatus.checking, this.busy = false, this.error, this.failedAttempts = 0, this.backupAvailable = false, this.lockedByUser = false});
  

@override@JsonKey() final  SessionStatus status;
@override@JsonKey() final  bool busy;
@override final  SessionError? error;
@override@JsonKey() final  int failedAttempts;
/// True when the vault file is damaged but a previous copy exists.
@override@JsonKey() final  bool backupAvailable;
/// The user pressed Lock, so do not prompt to unlock straight away.
@override@JsonKey() final  bool lockedByUser;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SessionStateCopyWith<_SessionState> get copyWith => __$SessionStateCopyWithImpl<_SessionState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SessionState&&(identical(other.status, status) || other.status == status)&&(identical(other.busy, busy) || other.busy == busy)&&(identical(other.error, error) || other.error == error)&&(identical(other.failedAttempts, failedAttempts) || other.failedAttempts == failedAttempts)&&(identical(other.backupAvailable, backupAvailable) || other.backupAvailable == backupAvailable)&&(identical(other.lockedByUser, lockedByUser) || other.lockedByUser == lockedByUser));
}


@override
int get hashCode {
    return Object.hash(runtimeType,status,busy,error,failedAttempts,backupAvailable,lockedByUser);
}

@override
String toString() {
    return 'SessionState(status: $status, busy: $busy, error: $error, failedAttempts: $failedAttempts, backupAvailable: $backupAvailable, lockedByUser: $lockedByUser)';
}


}

/// @nodoc
abstract mixin class _$SessionStateCopyWith<$Res> implements $SessionStateCopyWith<$Res> {
  factory _$SessionStateCopyWith(_SessionState value, $Res Function(_SessionState) _then) = __$SessionStateCopyWithImpl;
@override @useResult
$Res call({
 SessionStatus status, bool busy, SessionError? error, int failedAttempts, bool backupAvailable, bool lockedByUser
});




}
/// @nodoc
class __$SessionStateCopyWithImpl<$Res>
    implements _$SessionStateCopyWith<$Res> {
  __$SessionStateCopyWithImpl(this._self, this._then);

  final _SessionState _self;
  final $Res Function(_SessionState) _then;

/// Create a copy of SessionState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? busy = null,Object? error = freezed,Object? failedAttempts = null,Object? backupAvailable = null,Object? lockedByUser = null,}) {
  return _then(_SessionState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as SessionStatus,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as SessionError?,failedAttempts: null == failedAttempts ? _self.failedAttempts : failedAttempts // ignore: cast_nullable_to_non_nullable
as int,backupAvailable: null == backupAvailable ? _self.backupAvailable : backupAvailable // ignore: cast_nullable_to_non_nullable
as bool,lockedByUser: null == lockedByUser ? _self.lockedByUser : lockedByUser // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
