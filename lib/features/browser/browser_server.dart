import 'dart:async';
import 'dart:convert';
import 'dart:io';

typedef BrowserHandler = Future<Map<String, Object?>> Function(
  Map<String, Object?> request,
);

/// Where requests from the browser arrive. Open only while the vault is.
abstract interface class BrowserConnection {
  Future<void> start(BrowserHandler handle);
  Future<void> stop();
}

/// Listens for the native messaging host on a Unix socket that only this user
/// can open. One JSON object per line, one reply per request.
class BrowserServer implements BrowserConnection {
  BrowserServer(this.path);

  final String path;
  late BrowserHandler _handle;
  Future<void> _last = Future.value();
  static const _maxLine = 64 * 1024;
  ServerSocket? _server;
  final _open = <Socket>{};

  // One at a time: locking and unlocking quickly must not let an old stop
  // delete the new socket.
  Future<void> _queue(Future<void> Function() job) =>
      _last = _last.catchError((_) {}).then((_) => job());

  @override
  Future<void> start(BrowserHandler handle) => _queue(() async {
    _handle = handle;
    if (_server != null) return;
    await Process.run('chmod', ['700', File(path).parent.path]);
    if (FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound) {
      File(path).deleteSync();
    }
    final server = _server = await ServerSocket.bind(
      InternetAddress(path, type: InternetAddressType.unix),
      0,
    );
    await Process.run('chmod', ['600', path]);
    server.listen(_serve);
  });

  void _serve(Socket socket) {
    _open.add(socket);
    final buffer = <int>[];
    socket.listen(
      (chunk) async {
        buffer.addAll(chunk);
        final end = buffer.indexOf(10);
        if (end < 0) {
          if (buffer.length > _maxLine) socket.destroy();
          return;
        }
        final line = buffer.sublist(0, end);
        buffer.clear();
        Map<String, Object?> reply;
        try {
          reply = await _handle(
            (jsonDecode(utf8.decode(line)) as Map).cast<String, Object?>(),
          );
        } on Object {
          reply = {'error': 'bad-request'};
        }
        try {
          socket.write('${jsonEncode(reply)}\n');
          await socket.flush();
        } on Object {
          // The browser went away.
        }
      },
      onError: (_) {},
      onDone: () => _open.remove(socket),
    );
  }

  @override
  Future<void> stop() => _queue(() async {
    final server = _server;
    if (server == null) return;
    _server = null;
    await server.close();
    for (final s in _open.toList()) {
      s.destroy();
    }
    _open.clear();
    if (FileSystemEntity.typeSync(path) != FileSystemEntityType.notFound) {
      File(path).deleteSync();
    }
  });
}
