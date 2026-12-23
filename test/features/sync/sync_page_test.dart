import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/sync/discovery.dart';
import 'package:kavach/features/sync/handshake.dart';
import 'package:kavach/features/sync/identity.dart';
import 'package:kavach/features/sync/pairing_offer.dart';
import 'package:kavach/features/sync/sync_cubit.dart';
import 'package:kavach/features/sync/sync_protocol.dart';
import 'package:kavach/features/sync/sync_service.dart';
import 'package:kavach/features/sync/trust_store.dart';
import 'package:kavach/features/sync/view/sync_page.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../load_fonts.dart';

class FakeEngine implements SyncEngine {
  final _events = StreamController<SyncEvent>.broadcast();
  @override
  Stream<SyncEvent> get events => _events.stream;
  @override
  bool running = false;
  @override
  int? port;
  @override
  DeviceIdentity? me;
  @override
  List<TrustedPeer> peers = [];
  @override
  List<NearbyDevice> nearby = [];
  @override
  ConfirmPairing? confirmer;
  final synced = <String>[];
  bool? lastAnswer;
  final revoked = <String>[];
  String? renamedTo;

  @override
  Future<void> start() async {
    running = true;
    port = 53320;
  }

  @override
  Future<void> stop() async => running = false;

  @override
  Future<SyncOutcome> syncWith(InternetAddress host, int port) async {
    synced.add('${host.address}:$port');
    lastAnswer = await confirmer!(
      PeerInfo(name: 'Phone', publicKey: Uint8List(32), id: 'b' * 32),
      '123456',
    );
    if (lastAnswer!) {
      const o = SyncOutcome(
        peerName: 'Phone',
        changed: true,
        overwritten: ['AWS'],
        entryCount: 3,
      );
      _events.add(const SyncCompleted(o));
      return o;
    }
    _events.add(const SyncFailed('Pairing was declined.'));
    throw const PairingRejected();
  }

  final scans = <PairingOffer>[];
  var offersCancelled = 0;

  @override
  Future<PairingOffer> createOffer() async {
    await start();
    return PairingOffer(
      hosts: ['192.168.1.5'],
      port: 53320,
      publicKey: Uint8List(32),
      secret: Uint8List(16),
    );
  }

  @override
  void cancelOffer() => offersCancelled++;

  @override
  Future<SyncOutcome> pairWith(PairingOffer offer) async {
    scans.add(offer);
    const o = SyncOutcome(
      peerName: 'Phone',
      changed: false,
      overwritten: [],
      entryCount: 1,
    );
    _events.add(const SyncCompleted(o));
    return o;
  }

  @override
  Future<void> revoke(String id) async {
    revoked.add(id);
    peers = peers.where((p) => p.id != id).toList();
  }

  @override
  Future<void> rename(String name) async => renamedTo = name;

  @override
  Future<void> dispose() async => _events.close();
}

Future<(FakeEngine, SyncCubit)> pump(
  WidgetTester t, {
  FakeEngine? engine,
  bool available = true,
}) async {
  t.view.physicalSize = const Size(1000, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final e = engine ?? FakeEngine();
  e.me ??= await t.runAsync(() => DeviceIdentity.generate('Laptop'));
  final cubit = SyncCubit(available ? e : null);
  addTearDown(cubit.close);
  await t.pumpWidget(
    SuApp(
      home: BlocProvider.value(value: cubit, child: const SyncPage()),
    ),
  );
  return (e, cubit);
}

NearbyDevice nearby() => NearbyDevice(
  id: 'b' * 32,
  name: 'Phone',
  address: InternetAddress('192.168.1.7'),
  port: 53320,
  lastSeen: DateTime.now(),
);

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('off by default; turning on shows this device and nearby ones', (
    t,
  ) async {
    final (e, _) = await pump(t);
    expect(find.byKey(const Key('nearby-empty')), findsNothing);
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    expect(e.running, isTrue);
    expect(find.byKey(const Key('sync-me-name')), findsOneWidget);
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.byKey(const Key('nearby-empty')), findsOneWidget);
  });

  testWidgets('pairing shows the code, and approving completes the sync', (
    t,
  ) async {
    final e = FakeEngine()..nearby = [nearby()];
    await pump(t, engine: e);
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    expect(find.text('Pair'), findsOneWidget);
    await t.tap(find.byKey(Key('nearby-sync-${'b' * 32}')));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('123 456'), findsOneWidget);
    await t.tap(find.byKey(const Key('pair-approve')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.lastAnswer, isTrue);
    expect(find.textContaining('Synced with Phone'), findsOneWidget);
    expect(find.textContaining('AWS'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('"Codes differ" declines', (t) async {
    final e = FakeEngine()..nearby = [nearby()];
    await pump(t, engine: e);
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    await t.tap(find.byKey(Key('nearby-sync-${'b' * 32}')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('pair-decline')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.lastAnswer, isFalse);
    expect(find.textContaining('declined'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('connect by address validates the input', (t) async {
    final (e, _) = await pump(t);
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('sync-address')),
        matching: find.byType(EditableText),
      ),
      'not an ip',
    );
    await t.tap(find.byKey(const Key('sync-connect')));
    await t.pump();
    expect(find.textContaining('Enter an address'), findsOneWidget);
    expect(e.synced, isEmpty);
    await t.pump(const Duration(seconds: 4));

    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('sync-address')),
        matching: find.byType(EditableText),
      ),
      '10.0.0.5',
    );
    await t.tap(find.byKey(const Key('sync-connect')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.synced, ['10.0.0.5:53320']);
    await t.tap(find.byKey(const Key('pair-approve')));
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('trusted devices can be removed after confirming', (t) async {
    final e = FakeEngine()
      ..peers = [
        TrustedPeer(
          id: 'c' * 32,
          name: 'Tablet',
          publicKey: Uint8List(32),
          pairedAt: DateTime.utc(2026),
        ),
      ];
    await pump(t, engine: e);
    await t.pump();
    // The list loads when the cubit refreshes.
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    expect(find.text('Tablet'), findsOneWidget);
    expect(find.text('Never synced'), findsOneWidget);
    await t.tap(find.byKey(Key('peer-revoke-${'c' * 32}')));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('confirm-revoke')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.revoked, ['c' * 32]);
    expect(find.text('Tablet'), findsNothing);
  });

  testWidgets('renaming this device', (t) async {
    final (e, _) = await pump(t);
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    await t.tap(find.byKey(const Key('sync-rename')));
    await t.pump(const Duration(milliseconds: 300));
    await t.enterText(
      find.descendant(
        of: find.byKey(const Key('sync-rename-field')),
        matching: find.byType(EditableText),
      ),
      'Work laptop',
    );
    await t.tap(find.byKey(const Key('sync-rename-save')));
    await t.pump(const Duration(milliseconds: 300));
    expect(e.renamedTo, 'Work laptop');
  });

  testWidgets('says so when sync is unavailable', (t) async {
    await pump(t, available: false);
    expect(find.byKey(const Key('sync-unavailable')), findsOneWidget);
  });

  testWidgets('fits a phone', (t) async {
    final e = FakeEngine()..nearby = [nearby()];
    await pump(t, engine: e);
    t.view.physicalSize = const Size(360, 740);
    await t.tap(find.byKey(const Key('sync-toggle')));
    await t.pump();
    expect(t.takeException(), isNull);
  });

  testWidgets('shows a QR code and hides it again', (t) async {
    final (e, _) = await pump(t);
    await t.tap(find.byKey(const Key('qr-show')));
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('qr-code')), findsOneWidget);
    await t.tap(find.byKey(const Key('qr-hide')));
    await t.pump();
    expect(find.byKey(const Key('qr-code')), findsNothing);
    expect(e.offersCancelled, 1);
  });

  testWidgets('a scanned pairing code connects; other codes are refused', (
    t,
  ) async {
    final (e, cubit) = await pump(t);
    await cubit.scanned('https://example.com');
    await t.pump();
    expect(e.scans, isEmpty);
    expect(find.text('That is not a Kavach pairing code.'), findsOneWidget);
    await cubit.scanned((await e.createOffer()).encode());
    await t.pump();
    expect(e.scans.single.hosts, ['192.168.1.5']);
    await t.pump(const Duration(seconds: 6));
  });
}
