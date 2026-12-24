/// The browser's side of the connection, compiled on its own (no Flutter).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

const _max = 64 * 1024;

/// Reads one native messaging frame (4-byte length in host order, then JSON),
/// passes it to the app at [socketPath] and writes the framed reply.
Future<void> relayMessage(
  Stream<List<int>> input,
  void Function(List<int>) output,
  String socketPath,
) async {
  final reply = await _ask(await _read(input), socketPath);
  final body = utf8.encode(reply);
  final head = ByteData(4)..setUint32(0, body.length, Endian.host);
  output([...head.buffer.asUint8List(), ...body]);
}

Future<String?> _read(Stream<List<int>> input) async {
  final bytes = <int>[];
  int? length;
  await for (final chunk in input) {
    bytes.addAll(chunk);
    if (length == null && bytes.length >= 4) {
      length = ByteData.sublistView(Uint8List.fromList(bytes.sublist(0, 4)))
          .getUint32(0, Endian.host);
      if (length > _max) return null;
    }
    if (length != null && bytes.length >= length + 4) break;
  }
  if (length == null || bytes.length < length + 4) return null;
  try {
    // Re-encoded so it is certainly one line.
    return jsonEncode(
      jsonDecode(utf8.decode(bytes.sublist(4, length + 4))) as Map,
    );
  } on Object {
    return null;
  }
}

Future<String> _ask(String? request, String socketPath) async {
  if (request == null) return '{"error":"bad-request"}';
  Socket? socket;
  try {
    socket = await Socket.connect(
      InternetAddress(socketPath, type: InternetAddressType.unix),
      0,
    );
    socket.write('$request\n');
    await socket.flush();
    return await utf8.decoder
        .bind(socket)
        .transform(const LineSplitter())
        .first
        // Long enough for the user to approve a pairing.
        .timeout(const Duration(minutes: 2));
  } on Object {
    return '{"error":"unavailable"}';
  } finally {
    socket?.destroy();
  }
}
