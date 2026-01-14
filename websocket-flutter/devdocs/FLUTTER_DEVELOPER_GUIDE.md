# 🚀 Spring Boot Chat App - Complete Flutter Integration Guide

> **Author's Note**: This guide explains Spring Boot concepts and provides **complete Flutter code** to connect to this WebSocket-based chat backend.

---

## 📋 Table of Contents

1. [Quick Start - Flutter Setup](#quick-start---flutter-setup)
2. [Complete Flutter App Code](#complete-flutter-app-code)
3. [What is Spring Boot?](#what-is-spring-boot)
4. [Project Structure Explained](#project-structure-explained)
5. [How WebSocket Works](#how-websocket-works)
6. [API Endpoints Reference](#api-endpoints-reference)
7. [Troubleshooting](#troubleshooting)

---

## 🚀 Quick Start - Flutter Setup

### Step 1: Add Dependencies to `pubspec.yaml`

```yaml
dependencies:
  flutter:
    sdk: flutter
  stomp_dart_client: ^1.0.0
  http: ^1.1.0
  intl: ^0.18.0  # For date formatting
```

Run:
```bash
flutter pub get
```

### Step 2: Update Server URL

Change `YOUR_SERVER_IP` in the code below to:
- **Android Emulator**: `10.0.2.2`
- **iOS Simulator**: `localhost`
- **Real Device**: Your computer's IP address (e.g., `192.168.1.100`)

---

## 📱 Complete Flutter App Code

### File Structure:

```
lib/
├── main.dart
├── models/
│   └── message.dart
├── services/
│   ├── api_service.dart
│   └── websocket_service.dart
└── screens/
    ├── home_screen.dart
    └── chat_screen.dart
```

---

### 1. `lib/main.dart`

```dart
import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Chat App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}
```

---

### 2. `lib/models/message.dart`

```dart
class Message {
  final String sender;
  final String content;
  final DateTime? timeStamp;

  Message({
    required this.sender,
    required this.content,
    this.timeStamp,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      sender: json['sender'] ?? 'Unknown',
      content: json['content'] ?? '',
      timeStamp: json['timeStamp'] != null
          ? DateTime.tryParse(json['timeStamp'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'sender': sender,
      'content': content,
    };
  }
}
```

---

### 3. `lib/services/api_service.dart`

```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/message.dart';

class ApiService {
  // ⚠️ CHANGE THIS TO YOUR SERVER IP
  // Android Emulator: 10.0.2.2
  // iOS Simulator: localhost
  // Real Device: Your computer's IP (e.g., 192.168.1.100)
  static const String baseUrl = 'http://10.0.2.2:8080/api/v1/rooms';

  /// Create a new room
  static Future<Map<String, dynamic>?> createRoom(String roomId) async {
    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {'Content-Type': 'text/plain'},
        body: roomId, // Send as plain text, NOT JSON!
      );

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      } else if (response.statusCode == 400) {
        // Room already exists
        return {'exists': true, 'message': response.body};
      }
      return null;
    } catch (e) {
      print('Error creating room: $e');
      return null;
    }
  }

  /// Join an existing room
  static Future<Map<String, dynamic>?> joinRoom(String roomId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$roomId'),
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
      return null;
    } catch (e) {
      print('Error joining room: $e');
      return null;
    }
  }

  /// Get messages with pagination
  static Future<List<Message>> getMessages(
    String roomId, {
    int page = 0,
    int size = 50,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/$roomId/messages?page=$page&size=$size'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => Message.fromJson(json)).toList();
      }
      return [];
    } catch (e) {
      print('Error getting messages: $e');
      return [];
    }
  }
}
```

---

### 4. `lib/services/websocket_service.dart`

```dart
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
  static const String serverUrl = 'http://10.0.2.2:8080/chat';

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

    final message = Message(sender: sender, content: content);

    _stompClient!.send(
      destination: '/app/sendMessage/$roomId',
      body: jsonEncode(message.toJson()),
    );
    print('📤 Message sent to /app/sendMessage/$roomId');
  }

  /// Disconnect from WebSocket
  void disconnect() {
    _stompClient?.deactivate();
    _stompClient = null;
  }
}
```

---

### 5. `lib/screens/home_screen.dart`

```dart
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _roomController = TextEditingController();
  final _usernameController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _joinOrCreateRoom() async {
    final roomId = _roomController.text.trim();
    final username = _usernameController.text.trim();

    if (roomId.isEmpty || username.isEmpty) {
      setState(() => _errorMessage = 'Please enter both room ID and username');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    // Try to join existing room first
    var room = await ApiService.joinRoom(roomId);

    if (room == null) {
      // Room doesn't exist, create it
      room = await ApiService.createRoom(roomId);
    }

    setState(() => _isLoading = false);

    if (room != null && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ChatScreen(
            roomId: roomId,
            username: username,
          ),
        ),
      );
    } else {
      setState(() => _errorMessage = 'Failed to join/create room. Check server connection.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.deepPurple.shade900,
              Colors.purple.shade800,
              Colors.indigo.shade900,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo/Title
                  const Icon(
                    Icons.chat_bubble_rounded,
                    size: 80,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Flutter Chat',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Connect with Spring Boot WebSocket',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.white.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 48),

                  // Card with inputs
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.2),
                      ),
                    ),
                    child: Column(
                      children: [
                        // Username field
                        TextField(
                          controller: _usernameController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Your Name',
                            labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                            prefixIcon: const Icon(Icons.person, color: Colors.white70),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Room ID field
                        TextField(
                          controller: _roomController,
                          style: const TextStyle(color: Colors.white),
                          decoration: InputDecoration(
                            labelText: 'Room ID',
                            labelStyle: TextStyle(color: Colors.white.withOpacity(0.7)),
                            prefixIcon: const Icon(Icons.meeting_room, color: Colors.white70),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: Colors.white.withOpacity(0.3)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Colors.white),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Error message
                        if (_errorMessage != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              _errorMessage!,
                              style: const TextStyle(color: Colors.redAccent),
                              textAlign: TextAlign.center,
                            ),
                          ),

                        // Join button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _joinOrCreateRoom,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Join Chat Room',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _roomController.dispose();
    _usernameController.dispose();
    super.dispose();
  }
}
```

---

### 6. `lib/screens/chat_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/message.dart';
import '../services/api_service.dart';
import '../services/websocket_service.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String username;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.username,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final WebSocketService _wsService = WebSocketService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Message> _messages = [];
  bool _isConnected = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeChat();
  }

  Future<void> _initializeChat() async {
    // 1. Load existing messages from REST API
    final messages = await ApiService.getMessages(widget.roomId);
    setState(() {
      _messages.addAll(messages);
      _isLoading = false;
    });

    // 2. Connect to WebSocket for real-time messages
    _wsService.connect(
      roomId: widget.roomId,
      onMessage: (message) {
        setState(() {
          _messages.add(message);
        });
        _scrollToBottom();
      },
      onConnectedCallback: () {
        setState(() => _isConnected = true);
      },
      onErrorCallback: (error) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error), backgroundColor: Colors.red),
        );
      },
    );

    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _sendMessage() {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;

    _wsService.sendMessage(
      roomId: widget.roomId,
      sender: widget.username,
      content: content,
    );

    _messageController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Room: ${widget.roomId}'),
            Text(
              _isConnected ? '🟢 Connected' : '🔴 Connecting...',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Colors.deepPurple.shade800,
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.deepPurple.shade900,
              Colors.indigo.shade900,
            ],
          ),
        ),
        child: Column(
          children: [
            // Messages List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _messages.isEmpty
                      ? Center(
                          child: Text(
                            'No messages yet.\nBe the first to say hello! 👋',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 16,
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            final message = _messages[index];
                            final isMe = message.sender == widget.username;
                            return _buildMessageBubble(message, isMe);
                          },
                        ),
            ),

            // Message Input
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.3),
                border: Border(
                  top: BorderSide(color: Colors.white.withOpacity(0.1)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                        filled: true,
                        fillColor: Colors.white.withOpacity(0.1),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.deepPurple,
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      onPressed: _isConnected ? _sendMessage : null,
                      icon: const Icon(Icons.send),
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Message message, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.deepPurple
              : Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment:
              isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!isMe)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  message.sender,
                  style: TextStyle(
                    color: Colors.amber.shade300,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            Text(
              message.content,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message.timeStamp != null
                  ? DateFormat('HH:mm').format(message.timeStamp!)
                  : '',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _wsService.disconnect();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
```

---

## 🔌 API Endpoints Reference

### REST APIs

| Method | Endpoint | Body | Description |
|--------|----------|------|-------------|
| `POST` | `/api/v1/rooms` | Plain text: `"room-name"` | Create room |
| `GET` | `/api/v1/rooms/{roomId}` | - | Join room |
| `GET` | `/api/v1/rooms/{roomId}/messages?page=0&size=20` | - | Get messages |

### WebSocket (STOMP)

| Type | Endpoint | Description |
|------|----------|-------------|
| **Connect** | `http://SERVER:8080/chat` | SockJS connection URL |
| **Subscribe** | `/topic/room/{roomId}` | Receive room messages |
| **Send** | `/app/sendMessage/{roomId}` | Send message to room |

### Message JSON Format:

```json
{
  "sender": "username",
  "content": "Hello!",
  "timeStamp": "2026-01-06T21:30:00"
}
```

---

## 🐛 Troubleshooting

### 1. Connection Refused (Android Emulator)
```
❌ SocketException: Connection refused
```
**Fix**: Use `10.0.2.2` instead of `localhost`

### 2. iOS HTTP Error
Add to `ios/Runner/Info.plist`:
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

### 3. Android Cleartext Not Permitted
Add to `android/app/src/main/AndroidManifest.xml`:
```xml
<application
    android:usesCleartextTraffic="true"
    ...>
```

### 4. WebSocket Not Connecting
- Check server is running on port 8080
- Verify URL uses `http://` (not `ws://`) for SockJS
- Check firewall/network settings

---

## 🎯 Quick Checklist

- [ ] Add dependencies to `pubspec.yaml`
- [ ] Run `flutter pub get`
- [ ] Update server IP in `api_service.dart` and `websocket_service.dart`
- [ ] Add Android cleartext permission
- [ ] Add iOS ATS permission (if needed)
- [ ] Start Spring Boot server
- [ ] Run Flutter app

---

**Happy Coding! 🚀**
