import 'dart:convert';
import 'package:http/http.dart' as http;

/// ChatApi service for handling chatbot API communications
/// Provides a wrapper for chatbot API endpoints and handles user context
class ChatApi {
  final String baseUrl;
  final String userId;
  final int? weeksPostpartum;

  ChatApi({
    required this.baseUrl,
    required this.userId,
    this.weeksPostpartum,
  });

  /// Send a message to the chatbot API
  Future<String> sendMessage(String message) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/chat'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'message': message,
          'user_id': userId,
          'weeks_postpartum': weeksPostpartum,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['response'] ?? 'No response received';
      } else {
        return 'Error: ${response.statusCode} - ${response.reasonPhrase}';
      }
    } catch (e) {
      return 'Error connecting to chat service: $e';
    }
  }

  /// Get chat history for the user
  Future<List<Map<String, dynamic>>> getChatHistory() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/chat/history/$userId'),
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['history'] ?? []);
      } else {
        return [];
      }
    } catch (e) {
      return [];
    }
  }

  /// Check if the API service is available
  Future<bool> isServiceAvailable() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/health'),
        headers: {
          'Content-Type': 'application/json',
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
