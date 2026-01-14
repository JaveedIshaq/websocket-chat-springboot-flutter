//final String serverUrl = 'http://192.168.1.4:8080/chat'; // Change this!

import 'dart:convert';
import 'package:stomp_dart_client/stomp_dart_client.dart';
import '../models/message.dart';

class WebSocketService {
  StompClient? _stompClient;
  Function(Message)? onMessageReceived;
  Function()? onConnected;
  Function(String)? onError;

  // ⚠️ CHANGE THIS TO YOUR SERVER IP
  // Android Emulator: 10.0.2.2
  // iOS Simulator: localhost
  // Real Device: Your computer's IP
  static const String serverUrl = 'http://192.168.1.4:8080/chat';

  bool get isConnected => _stompClient?.connected ?? false;

  /// Connect to WebSocket and subscribe to room
  void connect({
    required String roomId,
    required Function(Message) onMessage,
    Function()? onConnectedCallback,
    Function(String)? onErrorCallback,
  }) {
    onMessageReceived = onMessage;
    onConnected = onConnectedCallback;
    onError = onErrorCallback;

    _stompClient = StompClient(
      config: StompConfig.sockJS(
        url: serverUrl,
        onConnect: (frame) {
          print('✅ WebSocket Connected!');
          _subscribeToRoom(roomId);
          onConnected?.call();
        },
        onWebSocketError: (error) {
          print('❌ WebSocket Error: $error');
          onError?.call('WebSocket Error: $error');
        },
        onStompError: (frame) {
          print('❌ STOMP Error: ${frame.body}');
          onError?.call('STOMP Error: ${frame.body}');
        },
        onDisconnect: (frame) {
          print('🔌 WebSocket Disconnected');
        },
        // Reconnect settings
        reconnectDelay: const Duration(seconds: 5),
      ),
    );

    _stompClient!.activate();
  }

  /// Subscribe to room messages
  void _subscribeToRoom(String roomId) {
    if (_stompClient == null || !_stompClient!.connected) return;

    _stompClient!.subscribe(
      destination: '/topic/room/$roomId',
      callback: (frame) {
        if (frame.body != null) {
          try {
            final json = jsonDecode(frame.body!);
            final message = Message.fromJson(json);
            onMessageReceived?.call(message);
          } catch (e) {
            print('Error parsing message: $e');
          }
        }
      },
    );
    print('📩 Subscribed to /topic/room/$roomId');
  }

  /// Send a message to the room
  void sendMessage({
    required String roomId,
    required String sender,
    required String content,
  }) {
    if (_stompClient == null || !_stompClient!.connected) {
      print('❌ Not connected to WebSocket');
      onError?.call('Not connected to server');
      return;
    }

    final messagePayload = {
      'sender': sender,
      'content': content,
      'roomId': roomId, // Backend requires this!
    };

    _stompClient!.send(
      destination: '/app/sendMessage/$roomId',
      body: jsonEncode(messagePayload),
    );
    print('📤 Message sent to /app/sendMessage/$roomId');
  }

  /// Disconnect from WebSocket
  void disconnect() {
    _stompClient?.deactivate();
    _stompClient = null;
  }
}
