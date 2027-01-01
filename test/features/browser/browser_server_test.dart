import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/browser/browser_server.dart';
import 'package:kavach/features/browser/native_host.dart';

/// One browser-style message: 4-byte length, then JSON.
List<int> frame(Object message) {
  final body = utf8.encode(jsonEncode(message));
  final head = ByteData(4)..setUint32(0, body.length, Endian.host);
  return [...head.buffer.asUint8List(), ...body];
}

Object? unframe(List<int> bytes) => jsonDecode(utf8.decode(bytes.sublist(4)));

void main() {
  late Directory dir;
  late String path;
  BrowserServer? server;

  setUp(() async {
    // Socket paths are limited to about 100 bytes, so not the deep temp dir.
    dir = await Directory('/tmp').createTemp('kv');
    path = '${dir.path}/b.sock';
  });
  tearDown(() async {
    await server?.stop();
    server = null;
    await dir.delete(recursive: true);
  });

  Future<Object?> relay(List<int> input) async {
    final out = <int>[];
    await relayMessage(Stream.value(input), out.addAll, path);
    return unframe(out);
  }

  test('a message travels to the app and back', () async {
    server = BrowserServer(path);
    await server!.start((m) async => {'echo': m['type']});
    expect(await relay(frame({'type': 'status'})), {'echo': 'status'});
  });

  test('only the owner can reach the socket', () async {
    server = BrowserServer(path);
    await server!.start((m) async => {});
    expect(FileStat.statSync(path).mode & 0x3f, 0, reason: 'group, others');
  }, testOn: 'posix');

  test('says so when the app is not there', () async {
    expect(await relay(frame({'type': 'status'})), {'error': 'unavailable'});
  });

  test('replaces a socket left behind, and removes it on stop', () async {
    File(path).writeAsStringSync('stale');
    server = BrowserServer(path);
    await server!.start((m) async => {'ok': true});
    expect(await relay(frame({})), {'ok': true});
    await server!.stop();
    expect(FileSystemEntity.typeSync(path), FileSystemEntityType.notFound);
  });

  test('rubbish gets an error, not a crash', () async {
    server = BrowserServer(path);
    await server!.start((m) async => {'ok': true});
    final socket = await Socket.connect(
      InternetAddress(path, type: InternetAddressType.unix),
      0,
    );
    socket.write('not json\n');
    final reply = await utf8.decoder
        .bind(socket)
        .transform(const LineSplitter())
        .first;
    expect(jsonDecode(reply), {'error': 'bad-request'});
    socket.destroy();
    expect(await relay([9, 0, 0, 0, 1]), {'error': 'bad-request'});
  });
}
