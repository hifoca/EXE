import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart'; // Thêm import này để sử dụng TapGestureRecognizer
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/ai_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AIScreen extends StatefulWidget {
  const AIScreen({super.key});

  @override
  State<AIScreen> createState() => _AIScreenState();
}

class _AIScreenState extends State<AIScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isConsentGranted = false;

  @override
  void initState() {
    super.initState();
    _checkAIConsent();
    Posthog().capture(eventName: 'ai_screen_viewed');
  }

  Future<void> _checkAIConsent() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _isConsentGranted = prefs.getBool('ai_consent_granted') ?? false;
    });
  }

  Future<void> _saveAIConsent(bool granted) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ai_consent_granted', granted);
    setState(() {
      _isConsentGranted = granted;
    });
  }

  void _showAIConsentPopup({required VoidCallback onAccepted}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.privacy_tip_outlined, color: AppColors.primary, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'Quyền riêng tư & AI',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'HES sử dụng mô hình trí tuệ nhân tạo Gemini từ Google để phân tích và cung cấp hướng dẫn sơ cứu.',
              style: TextStyle(fontSize: 15, height: 1.5, color: AppColors.textDark, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              '• Nội dung câu hỏi và hội thoại của bạn sẽ được gửi tới máy chủ của Google (Gemini) để xử lý.\n'
              '• Chúng tôi KHÔNG gửi thông tin cá nhân định danh trừ khi bạn tự nhập vào.\n'
              '• Dữ liệu này được sử dụng duy nhất cho mục đích hỗ trợ sơ cứu.',
              style: TextStyle(fontSize: 14, height: 1.6, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            const Text(
              'Bằng cách chọn "Đồng ý", bạn cho phép HES chia sẻ dữ liệu hội thoại với dịch vụ Google Gemini.',
              style: TextStyle(fontSize: 13, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Hủy', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                  ),
                ),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      _saveAIConsent(true);
                      Navigator.pop(context);
                      onAccepted();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Đồng ý', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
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

    return Container(
      color: AppColors.background,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)],
            ),
            child: const Center(
              child: Text(
                'TRỢ LÝ ẢO HES',
                style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.primary, letterSpacing: 1.2),
              ),
            ),
          ),
          
          Container(
            width: double.infinity,
            color: Colors.red.withOpacity(0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: const Row(
              children: [
                Icon(Icons.warning_rounded, color: Colors.redAccent, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'AI có thể sai sót. Luôn ưu tiên gọi 115 trong tình huống khẩn cấp.',
                    style: TextStyle(fontSize: 11, color: Colors.redAccent, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: aiProvider.messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: aiProvider.messages.length,
                    itemBuilder: (context, index) => _buildChatBubble(aiProvider.messages[index], size.width),
                  ),
          ),

          if (aiProvider.isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                  SizedBox(width: 8),
                  Text('HES đang xử lý...', style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic)),
                ],
              ),
            ),

          _buildInputArea(aiProvider, size.width),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.auto_awesome_rounded, size: 60, color: AppColors.primary.withOpacity(0.1)),
          const SizedBox(height: 16),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Hỏi tôi bất cứ điều gì về sơ cứu.\nThông tin dựa trên hướng dẫn từ AHA & WHO.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textGrey, fontSize: 14, height: 1.5, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openLink(String rawUrl) async {
    var cleanUrl = rawUrl.trim();

    while (cleanUrl.endsWith('.') ||
        cleanUrl.endsWith(',') ||
        cleanUrl.endsWith(';') ||
        cleanUrl.endsWith(')')) {
      cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    }

    if (!cleanUrl.startsWith('http://') && !cleanUrl.startsWith('https://')) {
      cleanUrl = 'https://$cleanUrl';
    }

    final uri = Uri.tryParse(cleanUrl);

    if (uri == null || uri.host.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link không hợp lệ.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Không thể mở link. Vui lòng thử lại.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      debugPrint('Lỗi mở link AI: $e');

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Có lỗi xảy ra khi mở link.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Widget _buildMessageText(Message msg) {
    final urlRegex = RegExp(
      r'(https?:\/\/[^\s]+|www\.[^\s]+)',
      caseSensitive: false,
    );

    final text = msg.text;
    final spans = <TextSpan>[];
    var currentIndex = 0;

    for (final match in urlRegex.allMatches(text)) {
      if (match.start > currentIndex) {
        spans.add(
          TextSpan(
            text: text.substring(currentIndex, match.start),
          ),
        );
      }

      final rawUrl = match.group(0)!;
      final visibleUrl = rawUrl.replaceAll(RegExp(r'[.,;)]$'), '');

      spans.add(
        TextSpan(
          text: visibleUrl,
          style: TextStyle(
            color: msg.isUser ? Colors.white : Colors.blue,
            decoration: TextDecoration.underline,
            fontWeight: FontWeight.w700,
          ),
          recognizer: TapGestureRecognizer()
            ..onTap = () => _openLink(visibleUrl),
        ),
      );

      currentIndex = match.start + rawUrl.length;
    }

    if (currentIndex < text.length) {
      spans.add(
        TextSpan(
          text: text.substring(currentIndex),
        ),
      );
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          color: msg.isUser ? Colors.white : AppColors.textDark,
          fontSize: 14.5,
          height: 1.4,
          fontWeight: msg.isUser ? FontWeight.w500 : FontWeight.w600,
        ),
        children: spans,
      ),
    );
  }

  Widget _buildChatBubble(Message msg, double width) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Align(
        alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: msg.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              constraints: BoxConstraints(maxWidth: width * 0.78),
              decoration: BoxDecoration(
                color: msg.isUser ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(msg.isUser ? 18 : 4),
                  bottomRight: Radius.circular(msg.isUser ? 4 : 18),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2))],
              ),
              child: _buildMessageText(msg),
            ),

          ],
        ),
      ),
    );
  }

  Widget _buildInputArea(AIProvider provider, double width) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: const Offset(0, -2))],
      ),
      child: Row(
        children: [
          // NÚT MICRO ĐÃ QUAY TRỞ LẠI
          GestureDetector(
            onTap: () {
              if (!_isConsentGranted) {
                _showAIConsentPopup(onAccepted: () {
                  Navigator.pushNamed(context, AppRoutes.voiceStep);
                });
                return;
              }
              Navigator.pushNamed(context, AppRoutes.voiceStep);
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: const BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mic_none_rounded, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Hỏi HES...',
                hintStyle: TextStyle(color: Colors.grey[400]),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
              ),
              onSubmitted: (_) => _handleSend(provider),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
            child: IconButton(
              onPressed: () => _handleSend(provider),
              icon: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  void _handleSend(AIProvider provider) {
    if (provider.isLoading) return;
    if (!_isConsentGranted) {
      _showAIConsentPopup(onAccepted: () => _sendMessage(provider));
    } else {
      _sendMessage(provider);
    }
  }

  void _sendMessage(AIProvider provider) async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    await provider.sendMessage(text);
    _scrollToBottom();
  }
}
