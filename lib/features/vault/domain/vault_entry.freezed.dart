// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'vault_entry.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$VaultEntry {

 String get id; String get title; DateTime get updatedAt; String get username; String get password; String get url; String get notes;/// `otpauth://totp/...` URI; the TOTP secret lives inside it.
 String? get totpUri; RecoveryCodes get recoveryCodes; DateTime? get expiresAt;@JsonKey(unknownEnumValue: EntryType.login) EntryType get type; List<String> get tags; bool get favorite;/// If set, rotating the password pushes expiry out by this many days.
 int? get rotationDays;/// Where autofill may offer this entry: `android:<package>:<cert sha256>`
/// for apps (the certificate pins the publisher) and `web:<domain>` for
/// websites.
 List<String> get autofillTargets;
/// Create a copy of VaultEntry
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VaultEntryCopyWith<VaultEntry> get copyWith => _$VaultEntryCopyWithImpl<VaultEntry>(this as VaultEntry, _$identity);

  /// Serializes this VaultEntry to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VaultEntry;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VaultEntry&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt)&&(identical(other.username, _this.username) || other.username == _this.username)&&(identical(other.password, _this.password) || other.password == _this.password)&&(identical(other.url, _this.url) || other.url == _this.url)&&(identical(other.notes, _this.notes) || other.notes == _this.notes)&&(identical(other.totpUri, _this.totpUri) || other.totpUri == _this.totpUri)&&(identical(other.recoveryCodes, _this.recoveryCodes) || other.recoveryCodes == _this.recoveryCodes)&&(identical(other.expiresAt, _this.expiresAt) || other.expiresAt == _this.expiresAt)&&(identical(other.type, _this.type) || other.type == _this.type)&&const DeepCollectionEquality().equals(other.tags, _this.tags)&&(identical(other.favorite, _this.favorite) || other.favorite == _this.favorite)&&(identical(other.rotationDays, _this.rotationDays) || other.rotationDays == _this.rotationDays)&&const DeepCollectionEquality().equals(other.autofillTargets, _this.autofillTargets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VaultEntry;
  return Object.hash(runtimeType,_this.id,_this.title,_this.updatedAt,_this.username,_this.password,_this.url,_this.notes,_this.totpUri,_this.recoveryCodes,_this.expiresAt,_this.type,const DeepCollectionEquality().hash(_this.tags),_this.favorite,_this.rotationDays,const DeepCollectionEquality().hash(_this.autofillTargets));
}

@override
String toString() {
  final _this = this as VaultEntry;
  return 'VaultEntry(id: ${_this.id}, title: ${_this.title}, updatedAt: ${_this.updatedAt}, username: ${_this.username}, password: ${_this.password}, url: ${_this.url}, notes: ${_this.notes}, totpUri: ${_this.totpUri}, recoveryCodes: ${_this.recoveryCodes}, expiresAt: ${_this.expiresAt}, type: ${_this.type}, tags: ${_this.tags}, favorite: ${_this.favorite}, rotationDays: ${_this.rotationDays}, autofillTargets: ${_this.autofillTargets})';
}


}

/// @nodoc
abstract mixin class $VaultEntryCopyWith<$Res>  {
  factory $VaultEntryCopyWith(VaultEntry value, $Res Function(VaultEntry) _then) = _$VaultEntryCopyWithImpl;
@useResult
$Res call({
 String id, String title, DateTime updatedAt, String username, String password, String url, String notes, String? totpUri, RecoveryCodes recoveryCodes, DateTime? expiresAt,@JsonKey(unknownEnumValue: EntryType.login) EntryType type, List<String> tags, bool favorite, int? rotationDays, List<String> autofillTargets
});


$RecoveryCodesCopyWith<$Res> get recoveryCodes;

}
/// @nodoc
class _$VaultEntryCopyWithImpl<$Res>
    implements $VaultEntryCopyWith<$Res> {
  _$VaultEntryCopyWithImpl(this._self, this._then);

  final VaultEntry _self;
  final $Res Function(VaultEntry) _then;

/// Create a copy of VaultEntry
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? title = null,Object? updatedAt = null,Object? username = null,Object? password = null,Object? url = null,Object? notes = null,Object? totpUri = freezed,Object? recoveryCodes = null,Object? expiresAt = freezed,Object? type = null,Object? tags = null,Object? favorite = null,Object? rotationDays = freezed,Object? autofillTargets = null,}) {
  return _then(VaultEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,totpUri: freezed == totpUri ? _self.totpUri : totpUri // ignore: cast_nullable_to_non_nullable
as String?,recoveryCodes: null == recoveryCodes ? _self.recoveryCodes : recoveryCodes // ignore: cast_nullable_to_non_nullable
as RecoveryCodes,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as EntryType,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,favorite: null == favorite ? _self.favorite : favorite // ignore: cast_nullable_to_non_nullable
as bool,rotationDays: freezed == rotationDays ? _self.rotationDays : rotationDays // ignore: cast_nullable_to_non_nullable
as int?,autofillTargets: null == autofillTargets ? _self.autofillTargets : autofillTargets // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of VaultEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RecoveryCodesCopyWith<$Res> get recoveryCodes {
  
  return $RecoveryCodesCopyWith<$Res>(_self.recoveryCodes, (value) {
    return _then(_self.copyWith(recoveryCodes: value));
  });
}
}


/// Adds pattern-matching-related methods to [VaultEntry].
extension VaultEntryPatterns on VaultEntry {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VaultEntry value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VaultEntry() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VaultEntry value)  $default,){
final _that = this;
switch (_that) {
case _VaultEntry():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VaultEntry value)?  $default,){
final _that = this;
switch (_that) {
case _VaultEntry() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String title,  DateTime updatedAt,  String username,  String password,  String url,  String notes,  String? totpUri,  RecoveryCodes recoveryCodes,  DateTime? expiresAt, @JsonKey(unknownEnumValue: EntryType.login)  EntryType type,  List<String> tags,  bool favorite,  int? rotationDays,  List<String> autofillTargets)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VaultEntry() when $default != null:
return $default(_that.id,_that.title,_that.updatedAt,_that.username,_that.password,_that.url,_that.notes,_that.totpUri,_that.recoveryCodes,_that.expiresAt,_that.type,_that.tags,_that.favorite,_that.rotationDays,_that.autofillTargets);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String title,  DateTime updatedAt,  String username,  String password,  String url,  String notes,  String? totpUri,  RecoveryCodes recoveryCodes,  DateTime? expiresAt, @JsonKey(unknownEnumValue: EntryType.login)  EntryType type,  List<String> tags,  bool favorite,  int? rotationDays,  List<String> autofillTargets)  $default,) {final _that = this;
switch (_that) {
case _VaultEntry():
return $default(_that.id,_that.title,_that.updatedAt,_that.username,_that.password,_that.url,_that.notes,_that.totpUri,_that.recoveryCodes,_that.expiresAt,_that.type,_that.tags,_that.favorite,_that.rotationDays,_that.autofillTargets);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String title,  DateTime updatedAt,  String username,  String password,  String url,  String notes,  String? totpUri,  RecoveryCodes recoveryCodes,  DateTime? expiresAt, @JsonKey(unknownEnumValue: EntryType.login)  EntryType type,  List<String> tags,  bool favorite,  int? rotationDays,  List<String> autofillTargets)?  $default,) {final _that = this;
switch (_that) {
case _VaultEntry() when $default != null:
return $default(_that.id,_that.title,_that.updatedAt,_that.username,_that.password,_that.url,_that.notes,_that.totpUri,_that.recoveryCodes,_that.expiresAt,_that.type,_that.tags,_that.favorite,_that.rotationDays,_that.autofillTargets);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VaultEntry extends VaultEntry {
  const _VaultEntry({required this.id, required this.title, required this.updatedAt, this.username = '', this.password = '', this.url = '', this.notes = '', this.totpUri, this.recoveryCodes = const RecoveryCodes(), this.expiresAt, @JsonKey(unknownEnumValue: EntryType.login) this.type = EntryType.login,  List<String> tags = const <String>[], this.favorite = false, this.rotationDays,  List<String> autofillTargets = const <String>[]}): _tags = tags,_autofillTargets = autofillTargets,super._();
  factory _VaultEntry.fromJson(Map<String, dynamic> json) => _$VaultEntryFromJson(json);

@override final  String id;
@override final  String title;
@override final  DateTime updatedAt;
@override@JsonKey() final  String username;
@override@JsonKey() final  String password;
@override@JsonKey() final  String url;
@override@JsonKey() final  String notes;
/// `otpauth://totp/...` URI; the TOTP secret lives inside it.
@override final  String? totpUri;
@override@JsonKey() final  RecoveryCodes recoveryCodes;
@override final  DateTime? expiresAt;
@override@JsonKey(unknownEnumValue: EntryType.login) final  EntryType type;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

@override@JsonKey() final  bool favorite;
/// If set, rotating the password pushes expiry out by this many days.
@override final  int? rotationDays;
/// Where autofill may offer this entry: `android:<package>:<cert sha256>`
/// for apps (the certificate pins the publisher) and `web:<domain>` for
/// websites.
 final  List<String> _autofillTargets;
/// Where autofill may offer this entry: `android:<package>:<cert sha256>`
/// for apps (the certificate pins the publisher) and `web:<domain>` for
/// websites.
@override@JsonKey() List<String> get autofillTargets {
  if (_autofillTargets is EqualUnmodifiableListView) return _autofillTargets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_autofillTargets);
}


/// Create a copy of VaultEntry
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VaultEntryCopyWith<_VaultEntry> get copyWith => __$VaultEntryCopyWithImpl<_VaultEntry>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VaultEntryToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VaultEntry&&(identical(other.id, id) || other.id == id)&&(identical(other.title, title) || other.title == title)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.username, username) || other.username == username)&&(identical(other.password, password) || other.password == password)&&(identical(other.url, url) || other.url == url)&&(identical(other.notes, notes) || other.notes == notes)&&(identical(other.totpUri, totpUri) || other.totpUri == totpUri)&&(identical(other.recoveryCodes, recoveryCodes) || other.recoveryCodes == recoveryCodes)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.type, type) || other.type == type)&&const DeepCollectionEquality().equals(other.tags, _tags)&&(identical(other.favorite, favorite) || other.favorite == favorite)&&(identical(other.rotationDays, rotationDays) || other.rotationDays == rotationDays)&&const DeepCollectionEquality().equals(other.autofillTargets, _autofillTargets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,title,updatedAt,username,password,url,notes,totpUri,recoveryCodes,expiresAt,type,const DeepCollectionEquality().hash(_tags),favorite,rotationDays,const DeepCollectionEquality().hash(_autofillTargets));
}

@override
String toString() {
    return 'VaultEntry(id: $id, title: $title, updatedAt: $updatedAt, username: $username, password: $password, url: $url, notes: $notes, totpUri: $totpUri, recoveryCodes: $recoveryCodes, expiresAt: $expiresAt, type: $type, tags: $tags, favorite: $favorite, rotationDays: $rotationDays, autofillTargets: $autofillTargets)';
}


}

/// @nodoc
abstract mixin class _$VaultEntryCopyWith<$Res> implements $VaultEntryCopyWith<$Res> {
  factory _$VaultEntryCopyWith(_VaultEntry value, $Res Function(_VaultEntry) _then) = __$VaultEntryCopyWithImpl;
@override @useResult
$Res call({
 String id, String title, DateTime updatedAt, String username, String password, String url, String notes, String? totpUri, RecoveryCodes recoveryCodes, DateTime? expiresAt,@JsonKey(unknownEnumValue: EntryType.login) EntryType type, List<String> tags, bool favorite, int? rotationDays, List<String> autofillTargets
});


@override $RecoveryCodesCopyWith<$Res> get recoveryCodes;

}
/// @nodoc
class __$VaultEntryCopyWithImpl<$Res>
    implements _$VaultEntryCopyWith<$Res> {
  __$VaultEntryCopyWithImpl(this._self, this._then);

  final _VaultEntry _self;
  final $Res Function(_VaultEntry) _then;

/// Create a copy of VaultEntry
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? title = null,Object? updatedAt = null,Object? username = null,Object? password = null,Object? url = null,Object? notes = null,Object? totpUri = freezed,Object? recoveryCodes = null,Object? expiresAt = freezed,Object? type = null,Object? tags = null,Object? favorite = null,Object? rotationDays = freezed,Object? autofillTargets = null,}) {
  return _then(_VaultEntry(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,notes: null == notes ? _self.notes : notes // ignore: cast_nullable_to_non_nullable
as String,totpUri: freezed == totpUri ? _self.totpUri : totpUri // ignore: cast_nullable_to_non_nullable
as String?,recoveryCodes: null == recoveryCodes ? _self.recoveryCodes : recoveryCodes // ignore: cast_nullable_to_non_nullable
as RecoveryCodes,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as EntryType,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,favorite: null == favorite ? _self.favorite : favorite // ignore: cast_nullable_to_non_nullable
as bool,rotationDays: freezed == rotationDays ? _self.rotationDays : rotationDays // ignore: cast_nullable_to_non_nullable
as int?,autofillTargets: null == autofillTargets ? _self._autofillTargets : autofillTargets // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of VaultEntry
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$RecoveryCodesCopyWith<$Res> get recoveryCodes {
  
  return $RecoveryCodesCopyWith<$Res>(_self.recoveryCodes, (value) {
    return _then(_self.copyWith(recoveryCodes: value));
  });
}
}

// dart format on
