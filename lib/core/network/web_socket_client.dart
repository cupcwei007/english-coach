import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';

enum ConnectionState {
  disconnected,
  connecting,
  connected,
}

class WebSocketClient {
  WebSocketChannel? _channel;
  ConnectionState _state = ConnectionState.disconnected;
  final _messageController = StreamController<Map<String, dynamic>>.broadcast();
  final _stateController = StreamController<ConnectionState>.broadcast();

  Stream<Map<String, dynamic>> get messages => _messageController.stream;
  Stream<ConnectionState> get state => _stateController.stream;
  ConnectionState get currentState => _state;

  Future<void> connect(String url, {String? token}) async {
    if (_state == ConnectionState.connected) return;

    _state = ConnectionState.connecting;
    _stateController.add(_state);

    try {
      final finalUrl = token != null ? '$url?token=$token' : url;
      final uri = Uri.parse(finalUrl);
      _channel = WebSocketChannel.connect(uri);

      await _channel!.ready;

      _state = ConnectionState.connected;
      _stateController.add(_state);

      _channel!.stream.listen(
        (data) {
          if (data is String) {
            try {
              final json = jsonDecode(data) as Map<String, dynamic>;
              _messageController.add(json);
            } catch (_) {}
          }
        },
        onError: (error) {
          _state = ConnectionState.disconnected;
          _stateController.add(_state);
        },
        onDone: () {
          _state = ConnectionState.disconnected;
          _stateController.add(_state);
        },
      );
    } catch (e) {
      _state = ConnectionState.disconnected;
      _stateController.add(_state);
      rethrow;
    }
  }

  void send(Map<String, dynamic> message) {
    if (_channel != null && _state == ConnectionState.connected) {
      _channel!.sink.add(jsonEncode(message));
    }
  }

  Future<void> disconnect() async {
    await _channel?.sink.close();
    _channel = null;
    _state = ConnectionState.disconnected;
    _stateController.add(_state);
  }

  void dispose() {
    disconnect();
    _messageController.close();
    _stateController.close();
  }
}
