import 'package:flutter/material.dart';
import '../widget/chatbot_system.dart';

class ChatBotPage extends StatelessWidget {
  const ChatBotPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("AI Fleex Support"),
        elevation: 0,
        backgroundColor: Colors.yellow,
        foregroundColor: Colors.black,
      ),
      // Set this to true so the ChatWidget pushes up when the keyboard opens
      resizeToAvoidBottomInset: true, 
      body: const ChatWidget(),
    );
  }
}