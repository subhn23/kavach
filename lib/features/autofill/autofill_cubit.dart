import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'autofill_platform.dart';
import 'domain/autofill_request.dart';

/// Holds the autofill request currently waiting for the user, if any.
class AutofillCubit extends Cubit<AutofillRequest?> {
  AutofillCubit(this._platform) : super(null) {
    _sub = _platform.notifications.listen((_) => refresh());
    refresh();
  }

  final AutofillPlatform _platform;
  StreamSubscription<void>? _sub;

  Future<void> refresh() async {
    try {
      final r = await _platform.pending();
      if (!isClosed) emit(r);
    } catch (_) {
      // No platform side (tests, desktop).
    }
  }

  Future<void> complete({String username = '', String password = ''}) async {
    emit(null);
    await _platform.complete(username: username, password: password);
  }

  Future<void> cancel() async {
    emit(null);
    await _platform.cancel();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
