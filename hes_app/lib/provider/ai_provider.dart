import 'package:flutter/material.dart';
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

    final response = await _aiService.sendMessage(text);

    _messages.add(Message(text: response, isUser: false, time: DateTime.now()));
    _isLoading = false;
    notifyListeners();
  }

  void clearChat() {
    _messages.clear();
    notifyListeners();
  }
}
