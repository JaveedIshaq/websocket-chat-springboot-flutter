import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/message.dart';

class ApiService {
  // ⚠️ CHANGE THIS TO YOUR SERVER IP
  // Android Emulator: 10.0.2.2
  // iOS Simulator: localhost
  // Real Device: Your computer's IP (e.g., 192.168.1.100)
  static const String baseUrl = 'http://192.168.1.4:8080/api/v1/rooms';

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
      final response = await http.get(Uri.parse('$baseUrl/$roomId'));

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
