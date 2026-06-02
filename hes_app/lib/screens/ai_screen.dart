import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/ai_provider.dart';

class AIScreen extends StatefulWidget {
  const AIScreen({super.key});

  @override
  State<AIScreen> createState() => _AIScreenState();
}

class _AIScreenState extends State<AIScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // THEO DÕI: Người dùng mở màn hình Chat AI
    Posthog().capture(eventName: 'ai_screen_viewed');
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

  @override
  Widget build(BuildContext context) {
    final aiProvider = Provider.of<AIProvider>(context);
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    final double screenHeight = size.height;

    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.015),
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Center(
                  child: Text(
                    'TRỢ LÝ ẢO HES',
                    style: TextStyle(
                      fontWeight: FontWeight.w900, 
                      color: AppColors.primary, 
                      letterSpacing: 1.2,
                      fontSize: screenWidth * 0.04,
                    ),
                  ),
                ),
                Positioned(
                  right: 10,
                  child: IconButton(
                    icon: const Icon(Icons.delete_sweep_outlined, color: Colors.grey, size: 20),
                    onPressed: () {
                      // THEO DÕI: Xóa lịch sử chat
                      Posthog().capture(eventName: 'ai_history_cleared');
                      aiProvider.clearChat();
                    },
                  ),
                )
              ],
            ),
          ),
          
          Expanded(
            child: aiProvider.messages.isEmpty
                ? _buildEmptyState(screenWidth)
                : ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.symmetric(
                      horizontal: screenWidth * 0.04, 
                      vertical: screenHeight * 0.02
                    ),
                    itemCount: aiProvider.messages.length,
                    itemBuilder: (context, index) {
                      final msg = aiProvider.messages[index];
                      return _buildChatBubble(msg, screenWidth);
                    },
                  ),
          ),

          if (aiProvider.isLoading)
            Padding(
              padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: screenWidth * 0.04, 
                    height: screenWidth * 0.04, 
                    child: const CircularProgressIndicator(strokeWidth: 2)
                  ),
                  SizedBox(width: screenWidth * 0.03),
                  Text(
                    'HES đang xử lý...',
                    style: TextStyle(
                      fontSize: screenWidth * 0.035, 
                      color: AppColors.textGrey, 
                      fontStyle: FontStyle.italic
                    ),
                  ),
                ],
              ),
            ),

          _buildInputArea(aiProvider, screenWidth, screenHeight),
        ],
      ),
    );
  }

  Widget _buildEmptyState(double width) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.auto_awesome_rounded, 
            size: width * 0.2, 
            color: AppColors.primary.withOpacity(0.1)
          ),
          SizedBox(height: width * 0.05),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: width * 0.1),
            child: Text(
              'Chào bạn! Tôi là trợ lý sơ cứu của HES. Hãy đặt câu hỏi hoặc dùng giọng nói để được hướng dẫn từng bước.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textGrey, 
                fontSize: width * 0.045, 
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(Message msg, double width) {
    return Padding(
      padding: EdgeInsets.only(bottom: width * 0.04),
      child: Align(
        alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: width * 0.045, 
                vertical: width * 0.035
              ),
              constraints: BoxConstraints(maxWidth: width * 0.8),
              decoration: BoxDecoration(
                color: msg.isUser ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(msg.isUser ? 20 : 0),
                  bottomRight: Radius.circular(msg.isUser ? 0 : 20),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04), 
                    blurRadius: 10, 
                    offset: const Offset(0, 4)
                  ),
                ],
              ),
              child: Text(
                msg.text,
                style: TextStyle(
                  color: msg.isUser ? Colors.white : AppColors.textDark,
                  fontSize: width * 0.042,
                  height: 1.4,
                  fontWeight: msg.isUser ? FontWeight.w500 : FontWeight.w600,
                ),
              ),
            ),
            SizedBox(height: width * 0.01),
            Text(
              msg.isUser ? 'Bạn' : 'HES Assistant',
              style: TextStyle(fontSize: width * 0.03, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputArea(AIProvider provider, double width, double height) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        width * 0.04, 
        height * 0.015, 
        width * 0.04, 
        height * 0.04
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 15)],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () {
              // THEO DÕI: Nhấn nút Mic từ màn hình Chat
              Posthog().capture(eventName: 'ai_mic_clicked');
              Navigator.pushNamed(context, AppRoutes.voiceStep);
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mic_none_rounded, color: AppColors.primary),
            ),
          ),
          SizedBox(width: width * 0.02),
          Expanded(
            child: TextField(
              controller: _controller,
              style: TextStyle(fontSize: width * 0.045),
              decoration: InputDecoration(
                hintText: 'Hỏi HES...',
                hintStyle: TextStyle(color: Colors.grey[400], fontSize: width * 0.04),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30), 
                  borderSide: BorderSide.none
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: width * 0.05, 
                  vertical: height * 0.01
                ),
              ),
              onSubmitted: (_) => _sendMessage(provider),
            ),
          ),
          SizedBox(width: width * 0.02),
          GestureDetector(
            onTap: provider.isLoading ? null : () => _sendMessage(provider),
            child: Container(
              width: width * 0.12,
              height: width * 0.12,
              decoration: BoxDecoration(
                color: provider.isLoading ? Colors.grey[300] : AppColors.primary,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.send_rounded, 
                color: Colors.white, 
                size: width * 0.05
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage(AIProvider provider) async {
    final text = _controller.text;
    if (text.trim().isEmpty) return;
    
    _controller.clear();
    await provider.sendMessage(text);
    _scrollToBottom();
  }
}
