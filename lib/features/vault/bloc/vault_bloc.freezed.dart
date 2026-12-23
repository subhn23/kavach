// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_bloc.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$VaultEvent {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultEvent);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'VaultEvent()';
}


}

/// @nodoc
class $VaultEventCopyWith<$Res>  {
$VaultEventCopyWith(VaultEvent _, $Res Function(VaultEvent) __);
}


/// Adds pattern-matching-related methods to [VaultEvent].
extension VaultEventPatterns on VaultEvent {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( _Started value)?  started,TResult Function( _Saved value)?  saved,TResult Function( _SavedMany value)?  savedMany,TResult Function( _Deleted value)?  deleted,TResult Function( _Rotated value)?  rotated,TResult Function( _QueryChanged value)?  queryChanged,TResult Function( _ErrorDismissed value)?  errorDismissed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Started() when started != null:
return started(_that);case _Saved() when saved != null:
return saved(_that);case _SavedMany() when savedMany != null:
return savedMany(_that);case _Deleted() when deleted != null:
return deleted(_that);case _Rotated() when rotated != null:
return rotated(_that);case _QueryChanged() when queryChanged != null:
return queryChanged(_that);case _ErrorDismissed() when errorDismissed != null:
return errorDismissed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( _Started value)  started,required TResult Function( _Saved value)  saved,required TResult Function( _SavedMany value)  savedMany,required TResult Function( _Deleted value)  deleted,required TResult Function( _Rotated value)  rotated,required TResult Function( _QueryChanged value)  queryChanged,required TResult Function( _ErrorDismissed value)  errorDismissed,}){
final _that = this;
switch (_that) {
case _Started():
return started(_that);case _Saved():
return saved(_that);case _SavedMany():
return savedMany(_that);case _Deleted():
return deleted(_that);case _Rotated():
return rotated(_that);case _QueryChanged():
return queryChanged(_that);case _ErrorDismissed():
return errorDismissed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( _Started value)?  started,TResult? Function( _Saved value)?  saved,TResult? Function( _SavedMany value)?  savedMany,TResult? Function( _Deleted value)?  deleted,TResult? Function( _Rotated value)?  rotated,TResult? Function( _QueryChanged value)?  queryChanged,TResult? Function( _ErrorDismissed value)?  errorDismissed,}){
final _that = this;
switch (_that) {
case _Started() when started != null:
return started(_that);case _Saved() when saved != null:
return saved(_that);case _SavedMany() when savedMany != null:
return savedMany(_that);case _Deleted() when deleted != null:
return deleted(_that);case _Rotated() when rotated != null:
return rotated(_that);case _QueryChanged() when queryChanged != null:
return queryChanged(_that);case _ErrorDismissed() when errorDismissed != null:
return errorDismissed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  started,TResult Function( VaultEntry entry)?  saved,TResult Function( List<VaultEntry> entries)?  savedMany,TResult Function( String id)?  deleted,TResult Function( String id,  String newPassword)?  rotated,TResult Function( VaultQuery query)?  queryChanged,TResult Function()?  errorDismissed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Started() when started != null:
return started();case _Saved() when saved != null:
return saved(_that.entry);case _SavedMany() when savedMany != null:
return savedMany(_that.entries);case _Deleted() when deleted != null:
return deleted(_that.id);case _Rotated() when rotated != null:
return rotated(_that.id,_that.newPassword);case _QueryChanged() when queryChanged != null:
return queryChanged(_that.query);case _ErrorDismissed() when errorDismissed != null:
return errorDismissed();case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  started,required TResult Function( VaultEntry entry)  saved,required TResult Function( List<VaultEntry> entries)  savedMany,required TResult Function( String id)  deleted,required TResult Function( String id,  String newPassword)  rotated,required TResult Function( VaultQuery query)  queryChanged,required TResult Function()  errorDismissed,}) {final _that = this;
switch (_that) {
case _Started():
return started();case _Saved():
return saved(_that.entry);case _SavedMany():
return savedMany(_that.entries);case _Deleted():
return deleted(_that.id);case _Rotated():
return rotated(_that.id,_that.newPassword);case _QueryChanged():
return queryChanged(_that.query);case _ErrorDismissed():
return errorDismissed();}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  started,TResult? Function( VaultEntry entry)?  saved,TResult? Function( List<VaultEntry> entries)?  savedMany,TResult? Function( String id)?  deleted,TResult? Function( String id,  String newPassword)?  rotated,TResult? Function( VaultQuery query)?  queryChanged,TResult? Function()?  errorDismissed,}) {final _that = this;
switch (_that) {
case _Started() when started != null:
return started();case _Saved() when saved != null:
return saved(_that.entry);case _SavedMany() when savedMany != null:
return savedMany(_that.entries);case _Deleted() when deleted != null:
return deleted(_that.id);case _Rotated() when rotated != null:
return rotated(_that.id,_that.newPassword);case _QueryChanged() when queryChanged != null:
return queryChanged(_that.query);case _ErrorDismissed() when errorDismissed != null:
return errorDismissed();case _:
  return null;

}
}

}

/// @nodoc


class _Started implements VaultEvent {
  const _Started();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Started);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'VaultEvent.started()';
}


}




/// @nodoc


class _Saved implements VaultEvent {
  const _Saved(this.entry);
  

 final  VaultEntry entry;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedCopyWith<_Saved> get copyWith => __$SavedCopyWithImpl<_Saved>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Saved&&(identical(other.entry, entry) || other.entry == entry));
}


@override
int get hashCode {
    return Object.hash(runtimeType,entry);
}

@override
String toString() {
    return 'VaultEvent.saved(entry: $entry)';
}


}

/// @nodoc
abstract mixin class _$SavedCopyWith<$Res> implements $VaultEventCopyWith<$Res> {
  factory _$SavedCopyWith(_Saved value, $Res Function(_Saved) _then) = __$SavedCopyWithImpl;
@useResult
$Res call({
 VaultEntry entry
});


$VaultEntryCopyWith<$Res> get entry;

}
/// @nodoc
class __$SavedCopyWithImpl<$Res>
    implements _$SavedCopyWith<$Res> {
  __$SavedCopyWithImpl(this._self, this._then);

  final _Saved _self;
  final $Res Function(_Saved) _then;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? entry = null,}) {
  return _then(_Saved(
null == entry ? _self.entry : entry // ignore: cast_nullable_to_non_nullable
as VaultEntry,
  ));
}

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$VaultEntryCopyWith<$Res> get entry {
  
  return $VaultEntryCopyWith<$Res>(_self.entry, (value) {
    return _then(_self.copyWith(entry: value));
  });
}
}

/// @nodoc


class _SavedMany implements VaultEvent {
  const _SavedMany( List<VaultEntry> entries): _entries = entries;
  

 final  List<VaultEntry> _entries;
 List<VaultEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}


/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedManyCopyWith<_SavedMany> get copyWith => __$SavedManyCopyWithImpl<_SavedMany>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedMany&&const DeepCollectionEquality().equals(other.entries, _entries));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_entries));
}

@override
String toString() {
    return 'VaultEvent.savedMany(entries: $entries)';
}


}

/// @nodoc
abstract mixin class _$SavedManyCopyWith<$Res> implements $VaultEventCopyWith<$Res> {
  factory _$SavedManyCopyWith(_SavedMany value, $Res Function(_SavedMany) _then) = __$SavedManyCopyWithImpl;
@useResult
$Res call({
 List<VaultEntry> entries
});




}
/// @nodoc
class __$SavedManyCopyWithImpl<$Res>
    implements _$SavedManyCopyWith<$Res> {
  __$SavedManyCopyWithImpl(this._self, this._then);

  final _SavedMany _self;
  final $Res Function(_SavedMany) _then;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? entries = null,}) {
  return _then(_SavedMany(
null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<VaultEntry>,
  ));
}


}

/// @nodoc


class _Deleted implements VaultEvent {
  const _Deleted(this.id);
  

 final  String id;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeletedCopyWith<_Deleted> get copyWith => __$DeletedCopyWithImpl<_Deleted>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Deleted&&(identical(other.id, id) || other.id == id));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id);
}

@override
String toString() {
    return 'VaultEvent.deleted(id: $id)';
}


}

/// @nodoc
abstract mixin class _$DeletedCopyWith<$Res> implements $VaultEventCopyWith<$Res> {
  factory _$DeletedCopyWith(_Deleted value, $Res Function(_Deleted) _then) = __$DeletedCopyWithImpl;
@useResult
$Res call({
 String id
});




}
/// @nodoc
class __$DeletedCopyWithImpl<$Res>
    implements _$DeletedCopyWith<$Res> {
  __$DeletedCopyWithImpl(this._self, this._then);

  final _Deleted _self;
  final $Res Function(_Deleted) _then;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,}) {
  return _then(_Deleted(
null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _Rotated implements VaultEvent {
  const _Rotated(this.id, this.newPassword);
  

 final  String id;
 final  String newPassword;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RotatedCopyWith<_Rotated> get copyWith => __$RotatedCopyWithImpl<_Rotated>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Rotated&&(identical(other.id, id) || other.id == id)&&(identical(other.newPassword, newPassword) || other.newPassword == newPassword));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id,newPassword);
}

@override
String toString() {
    return 'VaultEvent.rotated(id: $id, newPassword: $newPassword)';
}


}

/// @nodoc
abstract mixin class _$RotatedCopyWith<$Res> implements $VaultEventCopyWith<$Res> {
  factory _$RotatedCopyWith(_Rotated value, $Res Function(_Rotated) _then) = __$RotatedCopyWithImpl;
@useResult
$Res call({
 String id, String newPassword
});




}
/// @nodoc
class __$RotatedCopyWithImpl<$Res>
    implements _$RotatedCopyWith<$Res> {
  __$RotatedCopyWithImpl(this._self, this._then);

  final _Rotated _self;
  final $Res Function(_Rotated) _then;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? id = null,Object? newPassword = null,}) {
  return _then(_Rotated(
null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,null == newPassword ? _self.newPassword : newPassword // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class _QueryChanged implements VaultEvent {
  const _QueryChanged(this.query);
  

 final  VaultQuery query;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QueryChangedCopyWith<_QueryChanged> get copyWith => __$QueryChangedCopyWithImpl<_QueryChanged>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QueryChanged&&(identical(other.query, query) || other.query == query));
}


@override
int get hashCode {
    return Object.hash(runtimeType,query);
}

@override
String toString() {
    return 'VaultEvent.queryChanged(query: $query)';
}


}

/// @nodoc
abstract mixin class _$QueryChangedCopyWith<$Res> implements $VaultEventCopyWith<$Res> {
  factory _$QueryChangedCopyWith(_QueryChanged value, $Res Function(_QueryChanged) _then) = __$QueryChangedCopyWithImpl;
@useResult
$Res call({
 VaultQuery query
});




}
/// @nodoc
class __$QueryChangedCopyWithImpl<$Res>
    implements _$QueryChangedCopyWith<$Res> {
  __$QueryChangedCopyWithImpl(this._self, this._then);

  final _QueryChanged _self;
  final $Res Function(_QueryChanged) _then;

/// Create a copy of VaultEvent
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? query = null,}) {
  return _then(_QueryChanged(
null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as VaultQuery,
  ));
}


}

/// @nodoc


class _ErrorDismissed implements VaultEvent {
  const _ErrorDismissed();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ErrorDismissed);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'VaultEvent.errorDismissed()';
}


}




/// @nodoc
mixin _$VaultState {

 bool get loaded; List<VaultEntry> get entries; VaultQuery get query; DateTime? get now; VaultError? get error;
/// Create a copy of VaultState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VaultStateCopyWith<VaultState> get copyWith => _$VaultStateCopyWithImpl<VaultState>(this as VaultState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as VaultState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultState&&(identical(other.loaded, _this.loaded) || other.loaded == _this.loaded)&&const DeepCollectionEquality().equals(other.entries, _this.entries)&&(identical(other.query, _this.query) || other.query == _this.query)&&(identical(other.now, _this.now) || other.now == _this.now)&&(identical(other.error, _this.error) || other.error == _this.error));
}


@override
int get hashCode {
  final _this = this as VaultState;
  return Object.hash(runtimeType,_this.loaded,const DeepCollectionEquality().hash(_this.entries),_this.query,_this.now,_this.error);
}

@override
String toString() {
  final _this = this as VaultState;
  return 'VaultState(loaded: ${_this.loaded}, entries: ${_this.entries}, query: ${_this.query}, now: ${_this.now}, error: ${_this.error})';
}


}

/// @nodoc
abstract mixin class $VaultStateCopyWith<$Res>  {
  factory $VaultStateCopyWith(VaultState value, $Res Function(VaultState) _then) = _$VaultStateCopyWithImpl;
@useResult
$Res call({
 bool loaded, List<VaultEntry> entries, VaultQuery query, DateTime? now, VaultError? error
});




}
/// @nodoc
class _$VaultStateCopyWithImpl<$Res>
    implements $VaultStateCopyWith<$Res> {
  _$VaultStateCopyWithImpl(this._self, this._then);

  final VaultState _self;
  final $Res Function(VaultState) _then;

/// Create a copy of VaultState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? loaded = null,Object? entries = null,Object? query = null,Object? now = freezed,Object? error = freezed,}) {
  return _then(VaultState(
loaded: null == loaded ? _self.loaded : loaded // ignore: cast_nullable_to_non_nullable
as bool,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<VaultEntry>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as VaultQuery,now: freezed == now ? _self.now : now // ignore: cast_nullable_to_non_nullable
as DateTime?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as VaultError?,
  ));
}

}


/// Adds pattern-matching-related methods to [VaultState].
extension VaultStatePatterns on VaultState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VaultState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VaultState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VaultState value)  $default,){
final _that = this;
switch (_that) {
case _VaultState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VaultState value)?  $default,){
final _that = this;
switch (_that) {
case _VaultState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool loaded,  List<VaultEntry> entries,  VaultQuery query,  DateTime? now,  VaultError? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VaultState() when $default != null:
return $default(_that.loaded,_that.entries,_that.query,_that.now,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool loaded,  List<VaultEntry> entries,  VaultQuery query,  DateTime? now,  VaultError? error)  $default,) {final _that = this;
switch (_that) {
case _VaultState():
return $default(_that.loaded,_that.entries,_that.query,_that.now,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool loaded,  List<VaultEntry> entries,  VaultQuery query,  DateTime? now,  VaultError? error)?  $default,) {final _that = this;
switch (_that) {
case _VaultState() when $default != null:
return $default(_that.loaded,_that.entries,_that.query,_that.now,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _VaultState extends VaultState {
  const _VaultState({this.loaded = false,  List<VaultEntry> entries = const <VaultEntry>[], this.query = const VaultQuery(), this.now, this.error}): _entries = entries,super._();
  

@override@JsonKey() final  bool loaded;
 final  List<VaultEntry> _entries;
@override@JsonKey() List<VaultEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

@override@JsonKey() final  VaultQuery query;
@override final  DateTime? now;
@override final  VaultError? error;

/// Create a copy of VaultState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VaultStateCopyWith<_VaultState> get copyWith => __$VaultStateCopyWithImpl<_VaultState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VaultState&&(identical(other.loaded, loaded) || other.loaded == loaded)&&const DeepCollectionEquality().equals(other.entries, _entries)&&(identical(other.query, query) || other.query == query)&&(identical(other.now, now) || other.now == now)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,loaded,const DeepCollectionEquality().hash(_entries),query,now,error);
}

@override
String toString() {
    return 'VaultState(loaded: $loaded, entries: $entries, query: $query, now: $now, error: $error)';
}


}

/// @nodoc
abstract mixin class _$VaultStateCopyWith<$Res> implements $VaultStateCopyWith<$Res> {
  factory _$VaultStateCopyWith(_VaultState value, $Res Function(_VaultState) _then) = __$VaultStateCopyWithImpl;
@override @useResult
$Res call({
 bool loaded, List<VaultEntry> entries, VaultQuery query, DateTime? now, VaultError? error
});




}
/// @nodoc
class __$VaultStateCopyWithImpl<$Res>
    implements _$VaultStateCopyWith<$Res> {
  __$VaultStateCopyWithImpl(this._self, this._then);

  final _VaultState _self;
  final $Res Function(_VaultState) _then;

/// Create a copy of VaultState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? loaded = null,Object? entries = null,Object? query = null,Object? now = freezed,Object? error = freezed,}) {
  return _then(_VaultState(
loaded: null == loaded ? _self.loaded : loaded // ignore: cast_nullable_to_non_nullable
as bool,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<VaultEntry>,query: null == query ? _self.query : query // ignore: cast_nullable_to_non_nullable
as VaultQuery,now: freezed == now ? _self.now : now // ignore: cast_nullable_to_non_nullable
as DateTime?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as VaultError?,
  ));
}


}

// dart format on
