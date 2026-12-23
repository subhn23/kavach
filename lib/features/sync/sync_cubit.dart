import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'discovery.dart';
import 'handshake.dart';
import 'pairing_offer.dart';
import 'sync_service.dart';
import 'trust_store.dart';

class PendingPairing {
  const PendingPairing(this.peerName, this.code);
  final String peerName;
  final String code;
}

class SyncViewState {
  const SyncViewState({
    this.available = true,
    this.running = false,
    this.busy = false,
    this.myName,
    this.myId,
    this.port,
    this.peers = const [],
    this.nearby = const [],
    this.pairing,
    this.offer,
    this.message,
    this.messageIsError = false,
  });

  final bool available;
  final bool running;
  final bool busy;
  final String? myName;
  final String? myId;
  final int? port;
  final List<TrustedPeer> peers;
  final List<NearbyDevice> nearby;
  final PendingPairing? pairing;

  /// The pairing code being shown as QR, if any.
  final String? offer;
  final String? message;
  final bool messageIsError;

  SyncViewState copyWith({
    bool? running,
    bool? busy,
    String? myName,
    String? myId,
    Object? port = _keep,
    List<TrustedPeer>? peers,
    List<NearbyDevice>? nearby,
    Object? pairing = _keep,
    Object? offer = _keep,
    Object? message = _keep,
    bool? messageIsError,
  }) => SyncViewState(
    available: available,
    running: running ?? this.running,
    busy: busy ?? this.busy,
    myName: myName ?? this.myName,
    myId: myId ?? this.myId,
    port: identical(port, _keep) ? this.port : port as int?,
    peers: peers ?? this.peers,
    nearby: nearby ?? this.nearby,
    pairing: identical(pairing, _keep)
        ? this.pairing
        : pairing as PendingPairing?,
    offer: identical(offer, _keep) ? this.offer : offer as String?,
    message: identical(message, _keep) ? this.message : message as String?,
    messageIsError: messageIsError ?? this.messageIsError,
  );

  static const _keep = Object();
}

class SyncCubit extends Cubit<SyncViewState> {
  SyncCubit(this._engine) : super(SyncViewState(available: _engine != null)) {
    final e = _engine;
    if (e == null) return;
    e.confirmer = _ask;
    _sub = e.events.listen(_onEvent);
  }

  final SyncEngine? _engine;
  StreamSubscription<SyncEvent>? _sub;
  Completer<bool>? _answer;

  void _refresh() {
    final e = _engine;
    if (e == null || isClosed) return;
    emit(
      state.copyWith(
        running: e.running,
        port: e.port,
        myName: e.me?.name,
        myId: e.me?.id,
        peers: e.peers,
        nearby: e.nearby,
      ),
    );
  }

  Future<bool> _ask(PeerInfo peer, String code) {
    _answer?.complete(false);
    final c = _answer = Completer<bool>();
    if (!isClosed) {
      emit(state.copyWith(pairing: PendingPairing(peer.name, code)));
    }
    return c.future.timeout(const Duration(minutes: 3), onTimeout: () => false);
  }

  void answer(bool approve) {
    _answer?.complete(approve);
    _answer = null;
    emit(state.copyWith(pairing: null));
  }

  void _onEvent(SyncEvent ev) {
    if (isClosed) return;
    switch (ev) {
      case SyncCompleted(:final outcome):
        final extra = outcome.overwritten.isEmpty
            ? ''
            : ' Newer versions replaced: ${outcome.overwritten.join(', ')}.';
        emit(
          state.copyWith(
            pairing: null,
            offer: null,
            message: 'Synced with ${outcome.peerName}.$extra',
            messageIsError: false,
          ),
        );
      case SyncFailed(:final message):
        emit(
          state.copyWith(pairing: null, message: message, messageIsError: true),
        );
      case NearbyChanged():
        break;
    }
    _refresh();
  }

  Future<void> setRunning(bool on) async {
    final e = _engine;
    if (e == null) return;
    try {
      on ? await e.start() : await e.stop();
    } catch (err) {
      emit(
        state.copyWith(
          message: 'Could not start sync: $err',
          messageIsError: true,
        ),
      );
    }
    _refresh();
  }

  Future<void> _sync(InternetAddress host, int port) async {
    final e = _engine;
    if (e == null || state.busy) return;
    emit(state.copyWith(busy: true, message: null));
    try {
      await e.syncWith(host, port);
    } catch (_) {
      // Reported through events.
    }
    if (!isClosed) emit(state.copyWith(busy: false));
    _refresh();
  }

  Timer? _offerTimer;

  Future<void> showQr() async {
    final e = _engine;
    if (e == null) return;
    try {
      final o = await e.createOffer();
      if (isClosed) return;
      emit(state.copyWith(offer: o.encode(), message: null));
      _offerTimer?.cancel();
      _offerTimer = Timer(PairingOffer.lifetime, hideQr);
    } on HandshakeFailed catch (err) {
      emit(state.copyWith(message: err.message, messageIsError: true));
    } catch (err) {
      emit(
        state.copyWith(
          message: 'Could not show the code: $err',
          messageIsError: true,
        ),
      );
    }
    _refresh();
  }

  void hideQr() {
    _offerTimer?.cancel();
    _engine?.cancelOffer();
    if (!isClosed) emit(state.copyWith(offer: null));
  }

  /// Handles the text of a scanned QR code.
  Future<void> scanned(String text) async {
    final e = _engine;
    if (e == null || state.busy) return;
    final offer = PairingOffer.decode(text);
    if (offer == null) {
      emit(
        state.copyWith(
          message: 'That is not a Kavach pairing code.',
          messageIsError: true,
        ),
      );
      return;
    }
    emit(state.copyWith(busy: true, message: null));
    try {
      await e.pairWith(offer);
    } catch (_) {
      // Reported through events.
    }
    if (!isClosed) emit(state.copyWith(busy: false));
    _refresh();
  }

  Future<void> syncNearby(NearbyDevice d) => _sync(d.address, d.port);

  /// Accepts "192.168.1.20" or "192.168.1.20:53320".
  Future<void> syncAddress(String text) async {
    final t = text.trim();
    final m = RegExp(r'^([0-9.]+)(?::(\d{1,5}))?$').firstMatch(t);
    final host = m == null ? null : InternetAddress.tryParse(m.group(1)!);
    final port = int.tryParse(m?.group(2) ?? '53320');
    if (host == null || port == null || port < 1 || port > 65535) {
      emit(
        state.copyWith(
          message: 'Enter an address like 192.168.1.20 or 192.168.1.20:53320',
          messageIsError: true,
        ),
      );
      return;
    }
    await _sync(host, port);
  }

  Future<void> revoke(String id) async {
    await _engine?.revoke(id);
    _refresh();
  }

  Future<void> rename(String name) async {
    if (name.trim().isEmpty) return;
    await _engine?.rename(name.trim());
    _refresh();
  }

  void dismissMessage() => emit(state.copyWith(message: null));

  Future<void> load() async {
    _refresh();
  }

  @override
  Future<void> close() async {
    _offerTimer?.cancel();
    _answer?.complete(false);
    await _sub?.cancel();
    await _engine?.dispose();
    return super.close();
  }
}
