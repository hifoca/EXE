import 'package:flutter/material.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/service/ai_service.dart';

class Message {
  final String text;
  final bool isUser;
  final DateTime time;

  Message({required this.text, required this.isUser, required this.time});
}

class AIProvider extends ChangeNotifier {
  final AIService _aiService = AIService();
  final List<Message> _messages = [];
  bool _isLoading = false;

  List<Message> get messages => _messages;
  bool get isLoading => _isLoading;

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    _messages.add(Message(text: text, isUser: true, time: DateTime.now()));
    _isLoading = true;
    notifyListeners();

    // 2. THEO DÕI: Người dùng gửi tin nhắn cho AI
    Posthog().capture(
      eventName: 'ai_chat_sent',
      properties: {
        'message_length': text.length,
        'chat_history_count': _messages.length,
      },
    );

    try {
      final response = await _aiService.sendMessage(text);
      _messages.add(Message(text: response, isUser: false, time: DateTime.now()));
      
      // 3. THEO DÕI: AI phản hồi thành công
      Posthog().capture(eventName: 'ai_chat_responded');
      
    } catch (e) {
      // THEO DÕI: Lỗi khi chat với AI
      Posthog().capture(
        eventName: 'ai_chat_failed',
        properties: {'error': e.toString()},
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  void clearChat() {
    _messages.clear();
    // 4. THEO DÕI: Xóa lịch sử chat
    Posthog().capture(eventName: 'ai_chat_cleared');
    notifyListeners();
  }
}
