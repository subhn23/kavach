import 'dart:async';
import 'dart:collection';
import 'dart:io';
import 'dart:typed_data';

/// A reliable, ordered, message-framed pipe between two devices. It carries
/// no security of its own; [SecureSession] adds that.
abstract interface class FrameChannel {
  /// Single-subscription.
  Stream<Uint8List> get incoming;
  void send(Uint8List data);
  Future<void> close();
}

class ChannelClosed implements Exception {
  const ChannelClosed();
  @override
  String toString() => 'The other device disconnected.';
}

class ChannelTampered implements Exception {
  const ChannelTampered();
  @override
  String toString() => 'A message was altered, replayed or not meant for us.';
}

/// In-process pair, for tests and loopback.
class MemoryChannel implements FrameChannel {
  MemoryChannel._(this._in, this._peerIn);
  final StreamController<Uint8List> _in;
  final StreamController<Uint8List> _peerIn;

  static (MemoryChannel, MemoryChannel) pair() {
    final a = StreamController<Uint8List>();
    final b = StreamController<Uint8List>();
    return (MemoryChannel._(a, b), MemoryChannel._(b, a));
  }

  @override
  Stream<Uint8List> get incoming => _in.stream;

  @override
  void send(Uint8List data) {
    if (!_peerIn.isClosed) _peerIn.add(Uint8List.fromList(data));
  }

  @override
  Future<void> close() async {
    // Not awaited: done only completes once a listener drains the stream.
    if (!_peerIn.isClosed) unawaited(_peerIn.close());
    if (!_in.isClosed) unawaited(_in.close());
  }
}

/// TCP with a 4-byte big-endian length prefix per frame.
class SocketChannel implements FrameChannel {
  SocketChannel(this._socket) {
    _socket.listen(_onBytes, onDone: _finish, onError: (_) => _finish());
    // Write errors (the other side hung up) surface here; reading ends the
    // conversation, so they only need to be handled.
    _socket.done.then<void>((_) {}, onError: (Object _) {});
  }

  static const maxFrame = 64 * 1024 * 1024;

  static Future<SocketChannel> connect(
    InternetAddress host,
    int port, {
    Duration timeout = const Duration(seconds: 10),
  }) async => SocketChannel(await Socket.connect(host, port, timeout: timeout));

  final Socket _socket;
  final _out = StreamController<Uint8List>();
  final _buf = BytesBuilder(copy: false);
  Uint8List _pending = Uint8List(0);

  void _onBytes(Uint8List chunk) {
    _buf.add(_pending);
    _buf.add(chunk);
    var data = _buf.takeBytes();
    var off = 0;
    while (data.length - off >= 4) {
      final len = ByteData.sublistView(data, off, off + 4).getUint32(0);
      if (len > maxFrame) {
        _socket.destroy();
        _finish();
        return;
      }
      if (data.length - off - 4 < len) break;
      _out.add(Uint8List.fromList(data.sublist(off + 4, off + 4 + len)));
      off += 4 + len;
    }
    _pending = Uint8List.fromList(data.sublist(off));
    data = Uint8List(0);
  }

  void _finish() {
    if (!_out.isClosed) _out.close();
  }

  @override
  Stream<Uint8List> get incoming => _out.stream;

  @override
  void send(Uint8List data) {
    final h = ByteData(4)..setUint32(0, data.length);
    _socket.add(h.buffer.asUint8List());
    _socket.add(data);
  }

  @override
  Future<void> close() async {
    try {
      await _socket.flush();
      await _socket.close();
    } catch (_) {}
    _socket.destroy();
    _finish();
  }
}

/// Pull-style reader over a frame stream.
class FrameQueue {
  FrameQueue(Stream<Uint8List> s) {
    s.listen(
      (f) {
        final w = _waiting;
        if (w != null) {
          _waiting = null;
          w.complete(f);
        } else {
          _buf.add(f);
        }
      },
      onDone: () {
        _done = true;
        final w = _waiting;
        _waiting = null;
        w?.completeError(const ChannelClosed());
      },
      onError: (Object _) {},
      cancelOnError: false,
    );
  }

  final _buf = Queue<Uint8List>();
  Completer<Uint8List>? _waiting;
  bool _done = false;

  Future<Uint8List> next({Duration? timeout}) {
    if (_buf.isNotEmpty) return Future.value(_buf.removeFirst());
    if (_done) return Future.error(const ChannelClosed());
    final c = _waiting = Completer<Uint8List>();
    if (timeout == null) return c.future;
    return c.future.timeout(
      timeout,
      onTimeout: () {
        if (identical(_waiting, c)) _waiting = null;
        throw TimeoutException('No answer from the other device', timeout);
      },
    );
  }
}
