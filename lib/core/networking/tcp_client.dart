import 'dart:async';
import 'dart:convert';
import 'dart:io';

class TcpClient {
  Socket? _socket;
  StreamSubscription<String>? _subscription;
  final StreamController<String> _messages = StreamController<String>.broadcast();

  Stream<String> get messages => _messages.stream;
  bool get isConnected => _socket != null;

  Future<void> connect(String host, int port) async {
    await disconnect();
    final socket = await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 8),
    );
    _socket = socket;
    _subscription = socket
        .cast<List<int>>()
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .listen(
      _messages.add,
      onError: (Object error) => _messages.add('SOCKET_ERROR $error'),
      onDone: () {
        _socket = null;
        _messages.add('CONNECTION_CLOSED');
      },
      cancelOnError: false,
    );
  }

  void send(String message) {
    final socket = _socket;
    if (socket == null) throw StateError('TCP socket is not connected');
    socket.write('$message\n');
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    _socket?.destroy();
    _socket = null;
  }
}
