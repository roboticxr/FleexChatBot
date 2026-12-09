import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import '../services/chat_models.dart';

class ChatApi {
  static const String baseUrl = "****";

  // Generate a random session ID for this app instance
  static final String _sessionId = "user_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}";

  /// Send user message and get full bot response including categories and subcategories
  static Future<ChatBotResponse> sendMessage(
  String message, {
  String? categoryKey,
  String? subcategoryKey,
}) async {

  final Map<String, dynamic> payload = {
    "user_id": _sessionId, // Send ID to server
  };

if (message.isNotEmpty) {
  payload["message"] = message;
}
if (categoryKey != null) {
  payload["category"] = categoryKey;
}
if (subcategoryKey != null) {
  payload["subcategory"] = subcategoryKey;
}

final response = await http.post(
  Uri.parse("$baseUrl/chat"),
  headers: {"Content-Type": "application/json"},
  body: jsonEncode(payload),
);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      // Bot message
      final botMessage = ChatMessage(
        role: "bot",
        content: data['bot'] ?? "No response",
      );

      // Categories
      List<ChatCategory> categories = [];
      if (data['categories'] != null) {
        categories = (data['categories'] as List)
            .map((c) => ChatCategory.fromJson(c))
            .toList();
      }

      // Subcategories
      List<ChatCategory> subcategories = [];
      if (data['subcategories'] != null) {
        subcategories = (data['subcategories'] as List)
            .map((c) => ChatCategory.fromJson(c))
            .toList();
      }

      return ChatBotResponse(
        botMessage: botMessage,
        categories: categories,
        subcategories: subcategories,
        isHandoff: data['handoff'] ?? false,
        isAgentMode: data['agent_mode'] ?? false,
      );
    } else {
      return ChatBotResponse(
        botMessage: ChatMessage(role: "bot", content: "Server error."),
        categories: [],
        subcategories: [],
      );
    }
  }
  static Future<ChatBotResponse> getInitialData() async {
    final response = await http.get(Uri.parse("$baseUrl/chat"));
    
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return ChatBotResponse(
        botMessage: ChatMessage(
          role: "bot",
          content: data['bot'] ?? "Hello! How can I assist you today?",
        ),
        categories: data['categories'] != null
            ? (data['categories'] as List)
                .map((c) => ChatCategory.fromJson(c))
                .toList()
            : [],
        subcategories: [],
      );
    } else {
      return ChatBotResponse(
        botMessage: ChatMessage(role: "bot", content: "Unable to connect to assistant."),
        categories: [],
        subcategories: [],
      );
    }
  }

  /// Fetch main categories only
  static Future<List<ChatCategory>> getCategories() async {
    final response = await http.get(Uri.parse("$baseUrl/chat"));
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['categories'] != null) {
        return (data['categories'] as List)
            .map((c) => ChatCategory.fromJson(c))
            .toList();
      }
    }
    return [];
  }

  /// Poll for new messages from the agent
  static Future<PollResponse?> pollMessages() async {
    try {
      // Send user_id as query parameter
      final response = await http.get(Uri.parse("$baseUrl/poll?user_id=$_sessionId"));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List msgs = data['messages'] ?? [];
        final bool agentMode = data['agent_mode'] ?? false;
        return PollResponse(
          messages: msgs.map((m) => ChatMessage(role: "bot", content: m)).toList(),
          isAgentMode: agentMode,
        );
      }
    } catch (e) {
      // Silent fail for polling
    }
    return null;
  }
}
