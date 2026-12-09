// lib/models/chat_models.dart
import 'package:flutter/material.dart';

// Controller for text input
final TextEditingController chatController = TextEditingController();

// Message model
class ChatMessage {
  final String role; // "user" or "bot"
  final String content;

  ChatMessage({required this.role, required this.content});

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      role: json['role'] ?? 'bot',
      content: json['content'] ?? '',
    );
  }
}

class ChatCategory {
  final String key;
  final String name;

  ChatCategory({required this.key, required this.name});

  factory ChatCategory.fromJson(Map<String, dynamic> json) {
    return ChatCategory(
      key: json['key'] ?? '',
      name: json['name'] ?? '',
    );
  }
Map<String, dynamic> toMap() {
    return {
      'key': key,
      'name': name,
    };
  }
}

// New class to wrap a bot response with categories
class ChatBotResponse {
  final ChatMessage botMessage;
  final List<ChatCategory> categories;
  final List<ChatCategory> subcategories;
  final bool isHandoff;
  final bool isAgentMode;

  ChatBotResponse({
    required this.botMessage,
    required this.categories,
    required this.subcategories,
    this.isHandoff = false,
    this.isAgentMode = false,
  });
}

class PollResponse {
  final List<ChatMessage> messages;
  final bool isAgentMode;

  PollResponse({required this.messages, required this.isAgentMode});
}

// List of messages
List<ChatMessage> messages = [];

// Categories fetched from bot
List<Map<String, String>> categories = [];