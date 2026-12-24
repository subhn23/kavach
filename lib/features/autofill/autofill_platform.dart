import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import 'domain/autofill_request.dart';

/// The Android autofill service, seen from Dart.
abstract interface class AutofillPlatform {
  bool get isSupported;

  /// Fires when the service has a new request for Kavach to handle.
  Stream<void> get notifications;
  Future<AutofillRequest?> pending();

  /// Fill: the chosen credential goes back to the app. Save: done.
  Future<void> complete({String username = '', String password = ''});
  Future<void> cancel();

  Future<bool> isEnabled();
  Future<void> openSettings();

  /// True when an installed Chrome still uses its own autofill, so never asks
  /// Kavach. Null when there is no Chrome that can say.
  Future<bool?> chromeNeedsSetup();
  Future<void> openChromeSettings();
}

class NoAutofill implements AutofillPlatform {
  const NoAutofill();
  @override
  bool get isSupported => false;
  @override
  Stream<void> get notifications => const Stream.empty();
  @override
  Future<AutofillRequest?> pending() async => null;
  @override
  Future<void> complete({String username = '', String password = ''}) async {}
  @override
  Future<void> cancel() async {}
  @override
  Future<bool> isEnabled() async => false;
  @override
  Future<void> openSettings() async {}
  @override
  Future<bool?> chromeNeedsSetup() async => null;
  @override
  Future<void> openChromeSettings() async {}
}

class AndroidAutofill implements AutofillPlatform {
  AndroidAutofill() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'requestAvailable') _notes.add(null);
      return null;
    });
  }

  static const _channel = MethodChannel('dev.kavach/autofill');
  final _notes = StreamController<void>.broadcast();

  @override
  bool get isSupported => Platform.isAndroid;

  @override
  Stream<void> get notifications => _notes.stream;

  @override
  Future<AutofillRequest?> pending() async {
    final m = await _channel.invokeMapMethod<Object?, Object?>('getPending');
    return m == null ? null : AutofillRequest.fromMap(m);
  }

  @override
  Future<void> complete({String username = '', String password = ''}) =>
      _channel.invokeMethod('complete', {
        'username': username,
        'password': password,
      });

  @override
  Future<void> cancel() => _channel.invokeMethod('cancel');

  @override
  Future<bool> isEnabled() async =>
      await _channel.invokeMethod<bool>('isEnabled') ?? false;

  @override
  Future<void> openSettings() => _channel.invokeMethod('openSettings');

  @override
  Future<bool?> chromeNeedsSetup() =>
      _channel.invokeMethod<bool>('chromeNeedsSetup');

  @override
  Future<void> openChromeSettings() =>
      _channel.invokeMethod('openChromeSettings');
}
