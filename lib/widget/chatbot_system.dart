import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../services/chat_service.dart';
import '../services/chat_models.dart';
import '../widget/typing_indicator.dart';

class ChatWidget extends StatefulWidget {
  // onClose is now optional since the AppBar back button handles it
  final VoidCallback? onClose;

  const ChatWidget({super.key, this.onClose});

  @override
  State<ChatWidget> createState() => _ChatWidgetState();
}

class _ChatWidgetState extends State<ChatWidget> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _messages = [];
  List<ChatCategory> _categories = [];
  List<ChatCategory> _subcategories = [];
  String? _selectedCategoryKey;
  bool _isLoading = false;
  Timer? _pollingTimer;
  bool _isAgentActive = false;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    // Poll for agent messages every 3 seconds
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) => _checkForAgentMessages());
  }

  Future<void> _loadInitialData() async {
    setState(() => _isLoading = true);
    try {
      final cats = await ChatApi.getCategories();
      final response = await ChatApi.getInitialData();

      if (!mounted) return;

      setState(() {
        _messages.add(response.botMessage);
        _categories = cats;
      });
      _scrollToBottom();
    } catch (e) {
      debugPrint("Error loading initial chat data: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _checkForAgentMessages() async {
    // Don't poll if we are already loading a normal response to avoid jumping
    if (_isLoading) return;

    final pollResult = await ChatApi.pollMessages();
    
    if (pollResult != null && mounted) {
      setState(() {
        _isAgentActive = pollResult.isAgentMode;
        if (pollResult.messages.isNotEmpty) {
          _messages.addAll(pollResult.messages);
          _scrollToBottom();
        }
      });
    }
  }

  Future<void> _sendMessage({String? categoryKey, String? subcategoryKey}) async {
  final String userInput = _controller.text.trim();
  final String messageToSend = subcategoryKey ?? userInput;

  if (messageToSend.isEmpty && categoryKey == null) return;

  // Add user message if typed manually
  if (userInput.isNotEmpty) {
    if (userInput != "/connect_agent" && userInput != "/disconnect") {
      setState(() {
        _messages.add(ChatMessage(role: "user", content: userInput));
      });
    }
    _controller.clear();
  }

  // Determine if we should show typing indicator
  final bool shouldShowLoading =
      subcategoryKey != null || categoryKey == null;

  ChatMessage? typingMessage;

  setState(() => _isLoading = true);
  _scrollToBottom();

  // Show typing bubble ONLY when needed
  if (shouldShowLoading) {
    typingMessage = ChatMessage(
      role: "bot",
      content: "__typing__",
    );

    setState(() {
      _messages.add(typingMessage!);
    });

    _scrollToBottom();
  }

  try {
    final response = await ChatApi.sendMessage(
      userInput,
      categoryKey: categoryKey,
      subcategoryKey: subcategoryKey,
    );

    if (!mounted) return;

    if (shouldShowLoading) {
      await Future.delayed(const Duration(milliseconds: 1500));
    }

    if (response != null) {
      setState(() {
        // Remove typing bubble if it exists
        if (shouldShowLoading && typingMessage != null) {
          _messages.remove(typingMessage);
        }

        // Add real bot reply
        if (response.botMessage.content.isNotEmpty) {
          _messages.add(response.botMessage);
        }

        if (categoryKey != null && subcategoryKey == null) {
          // Main category selected → show subcategories instantly
          _subcategories = response.subcategories;
          _selectedCategoryKey = categoryKey;
        } else {
          // Subcategory or user typed message
          if (response.categories.isNotEmpty) {
            _categories = response.categories;
          }
          _subcategories = response.subcategories;
        }

        if (response.isHandoff) {
          _showHandoffDialog();
        }

        setState(() {
          _isAgentActive = response.isAgentMode;
        });
      });
    }
  } catch (e) {
    debugPrint("Error sending message: $e");
  } finally {
    setState(() => _isLoading = false);
    _scrollToBottom();
  }
}

  void _scrollToBottom() {
    // PostFrameCallback ensures the list has rendered the new message before scrolling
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

  void _backToMainCategories() {
    setState(() {
      _subcategories = [];
      _selectedCategoryKey = null;
    });

    // Safety check: If main categories are missing, fetch them again
    if (_categories.isEmpty) {
      setState(() => _isLoading = true);
      ChatApi.getCategories().then((cats) {
        if (mounted) {
          setState(() => _categories = cats);
        }
      }).whenComplete(() {
        if (mounted) setState(() => _isLoading = false);
      });
    }
  }

  void _showHandoffDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Live Agent Support"),
        content: const Text("Would you like to connect with a customer service representative?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Send the special command to the backend
              _controller.text = "/connect_agent";
              _sendMessage(); 
              // Clear controller visually just in case, though _sendMessage does it
              _controller.clear();
            },
            child: const Text("Connect"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryBlue = Theme.of(context).primaryColor;
    return SafeArea(
      child: Container(
      // Removed fixed width/height/elevation so it fills the ChatBotPage body
      color: Colors.white,
      child: Column(
        children: [
          // Messages List
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg.role == "user";

                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: EdgeInsets.only(
                      bottom: 12.h,
                      left: isUser ? 50.w : 0,
                      right: isUser ? 0 : 50.w,
                    ),
                    padding: EdgeInsets.all(12.w),
                    decoration: BoxDecoration(
                      color: isUser ? primaryBlue : Colors.grey.shade100,
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(16.r),
                        topRight: Radius.circular(16.r),
                        bottomLeft: isUser ? Radius.circular(16.r) : Radius.zero,
                        bottomRight: isUser ? Radius.zero : Radius.circular(16.r),
                      ),
                    ),
                    child: msg.content == "__typing__"
    ? const TypingIndicator()
    : Text(
                      msg.content,
                      style: TextStyle(
                        color: isUser ? Colors.white : Colors.black87,
                        fontSize: 14.sp,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Chips/Suggestions Area
          _buildQuickActions(),

          // Input Area
          _buildInputArea(primaryBlue),
        ],
      ),
      ),
    );
  }

  Widget _buildQuickActions() {
    if (_isLoading) return const SizedBox.shrink();

    if (_isAgentActive) {
      return Container(
        padding: EdgeInsets.symmetric(vertical: 8.h),
        child: Center(
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            icon: const Icon(Icons.exit_to_app, color: Colors.white),
            label: const Text("End Live Chat", style: TextStyle(color: Colors.white)),
            onPressed: () => _sendMessage(subcategoryKey: "/disconnect"),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: _selectedCategoryKey == null
          ? _buildChipList(_categories, (cat) => _sendMessage(categoryKey: cat.key))
          : Row(
              children: [
                IconButton(icon: const Icon(Icons.arrow_back_ios_new, size: 18), onPressed: _backToMainCategories),
                Expanded(child: _buildChipList(_subcategories, (sub) => _sendMessage(subcategoryKey: sub.key))),
              ],
            ),
    );
  }

  Widget _buildChipList(List<dynamic> items, Function(dynamic) onSelected) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 16.w),
      child: Row(
        children: items.map((item) {
          return Padding(
            padding: EdgeInsets.only(right: 8.w),
            child: ActionChip(
              label: Text(item.name, style: TextStyle(fontSize: 12.sp)),
              onPressed: () => onSelected(item),
              backgroundColor: Colors.grey.shade50,
              shape: StadiumBorder(side: BorderSide(color: Colors.grey.shade300)),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInputArea(Color primaryBlue) {
  // Safely handle keyboard inset to prevent negative values
  final double keyboardInset = MediaQuery.of(context).viewInsets.bottom;
  final double safeInset = keyboardInset.clamp(0.0, double.infinity);

  return Container(
    padding: EdgeInsets.fromLTRB(
      16.w,
      8.h,
      16.w,
      24.h + safeInset, // now safe even if Flutter returns negative
    ),
    decoration: BoxDecoration(
      color: Colors.white,
      boxShadow: [
        BoxShadow(
          color: Colors.black12,
          blurRadius: 4,
          offset: const Offset(0, -2),
        ),
      ],
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _sendMessage(),
            decoration: InputDecoration(
              hintText: "Type a message...",
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(30.r),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
            ),
          ),
        ),
        SizedBox(width: 8.w),
        CircleAvatar(
          backgroundColor: Colors.yellow,
          child: IconButton(
            icon: const Icon(Icons.send_rounded, color: Colors.black),
            onPressed: () => _sendMessage(),
          ),
        ),
      ],
    ),
  );
}
}