import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/voice_ai_provider.dart';
import 'package:hes_app/provider/subscription_provider.dart';
import 'package:hes_app/provider/auth_provider.dart';

class VoiceStepScreen extends StatefulWidget {
  const VoiceStepScreen({super.key});

  @override
  State<VoiceStepScreen> createState() => _VoiceStepScreenState();
}

class _VoiceStepScreenState extends State<VoiceStepScreen> {
  late stt.SpeechToText _speech;
  late FlutterTts _tts;
  bool _isListening = false;
  bool _isChecking = false; 
  String _recognizedText = 'Nhấn giữ Mic và nói tình huống khẩn cấp...';

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _tts = FlutterTts();
    _initVoice();
  }

  Future<void> _initVoice() async {
    await _tts.setLanguage("vi-VN");
    await _tts.setSpeechRate(0.6);
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    super.dispose();
  }

  // HÀM ĐỌC LIỀN MẠCH: Loại bỏ xuống dòng (\n) để AI đọc mượt, không ngắt quãng
  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await _tts.stop();
      String cleanText = text.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
      await _tts.speak(cleanText);
    }
  }

  // --- HÀM XỬ LÝ CHẶN 5 LẦN & CHUYỂN MÀN HÌNH ---
  void _handleNextStep() async {
    final vp = Provider.of<VoiceAIProvider>(context, listen: false);
    final sub = Provider.of<SubscriptionProvider>(context, listen: false);
    final auth = Provider.of<AuthProvider>(context, listen: false);

    // 1. Tăng biến đếm lượt bấm ngay lập tức
    int currentCount = vp.incrementClick();
    debugPrint('--- [LIMIT CHECK] Lượt bấm thứ: $currentCount ---');

    // 2. Kiểm tra nếu chạm mốc 5
    if (currentCount >= 5) {
      setState(() => _isChecking = true);
      String? userUuid = auth.userProfile?.uuid ?? auth.user?.id;
      
      if (userUuid != null) {
        // 3. KIỂM TRA CSDL THẬT (Gọi lên Supabase)
        bool isPremium = await sub.checkStatus(userUuid);
        setState(() => _isChecking = false);

        if (!isPremium) {
          await _speak("Bạn đã xem hết số bước miễn phí. Vui lòng đăng ký gói thành viên HES cộng để có được những hướng dẫn tiếp theo và bảo vệ sức khỏe tốt nhất nhé.");
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Vui lòng nâng cấp Premium để xem tiếp!'), backgroundColor: Colors.orange),
            );
            // CHUYỂN MÀN HÌNH THANH TOÁN
            Navigator.pushNamed(context, AppRoutes.subscription);
          }
          return; 
        }
      } else {
        setState(() => _isChecking = false);
        Navigator.pushNamed(context, AppRoutes.login);
        return;
      }
    }

    // 4. Nếu chưa bị chặn thì qua bước mới
    if (vp.currentStepIndex < vp.steps.length - 1) {
      vp.nextStep();
      _speak("Bước ${vp.currentStepIndex + 1}: ${vp.steps[vp.currentStepIndex].stepDescription}");
    }
  }

  void _startListening() async {
    await _tts.stop();
    bool available = await _speech.initialize(
      onStatus: (s) => debugPrint('STT Status: $s'),
      onError: (e) => debugPrint('STT Error: $e'),
    );
    if (available) {
      setState(() {
        _isListening = true;
        _recognizedText = 'HES đang nghe... Hãy nói đi';
      });
      await _speech.listen(
        localeId: "vi-VN",
        onResult: (result) => setState(() => _recognizedText = result.recognizedWords),
      );
    }
  }

  void _stopListening() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      if (_recognizedText.isNotEmpty && _recognizedText != 'HES đang nghe...') {
        final vp = Provider.of<VoiceAIProvider>(context, listen: false);
        await vp.findSituation(_recognizedText);
        if (vp.steps.isNotEmpty) {
          _speak("HES đã tìm thấy hướng dẫn. Bước 1: ${vp.steps[0].stepDescription}");
        } else {
          _speak("Rất tiếc, mình chưa tìm thấy thông tin sơ cứu cho trường hợp này.");
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final vp = Provider.of<VoiceAIProvider>(context);
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: RichText(
          text: TextSpan(
            style: TextStyle(fontSize: size.width * 0.08, fontWeight: FontWeight.bold, fontFamily: 'Nunito'),
            children: const [
              TextSpan(text: 'HES', style: TextStyle(color: Colors.white)),
              TextSpan(text: '+', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        centerTitle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(30))),
        toolbarHeight: 70,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 10),
                // Recognized text
                SizedBox(
                  height: 45,
                  child: Center(
                    child: Text(
                      _recognizedText, 
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 15, fontStyle: FontStyle.italic, color: _isListening ? Colors.red : Colors.grey)
                    ),
                  ),
                ),
                
                // 2. Hình ảnh minh họa - Flexible
                const SizedBox(height: 5),
                Flexible(
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    constraints: BoxConstraints(maxHeight: size.height * 0.22),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(20),
                      image: (vp.steps.isNotEmpty && vp.steps[vp.currentStepIndex].imageUrl != null)
                        ? DecorationImage(image: NetworkImage(vp.steps[vp.currentStepIndex].imageUrl!), fit: BoxFit.contain)
                        : null,
                    ),
                    child: (vp.steps.isEmpty || vp.steps[vp.currentStepIndex].imageUrl == null)
                      ? const Icon(Icons.medical_services_outlined, size: 60, color: Colors.grey)
                      : null,
                  ),
                ),

                if (vp.steps.isNotEmpty) ...[
                  const SizedBox(height: 15),
                  // 3. Tiêu đề bước
                  Text(
                    "BƯỚC ${vp.currentStepIndex + 1} / ${vp.steps.length}",
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.primary),
                  ),
                  const SizedBox(height: 5),
                  // 4. Nội dung bước - Dùng Expanded + Scroll nội bộ để TRIỆT TIÊU VỆT VÀNG
                  Expanded(
                    flex: 4,
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Center(
                        child: Text(
                          vp.steps[vp.currentStepIndex].stepDescription,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, height: 1.3),
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 10),

                  // 5. Nút điều hướng
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _navBtn(Icons.keyboard_double_arrow_left_rounded, "QUAY LẠI", vp.currentStepIndex > 0 ? () {
                        vp.previousStep();
                        _speak(vp.steps[vp.currentStepIndex].stepDescription);
                      } : null),
                      _navBtn(Icons.keyboard_double_arrow_right_rounded, "TIẾP THEO", _handleNextStep),
                    ],
                  ),
                ] else ...[
                  const Spacer(),
                ],
                const SizedBox(height: 100), // Chừa chỗ cho Mic
              ],
            ),
          ),
          
          // Thanh Bottom Mic cố định
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              height: 100, width: double.infinity, color: AppColors.primary,
              child: Stack(
                clipBehavior: Clip.none, alignment: Alignment.center,
                children: [
                  Positioned(
                    top: -40,
                    child: GestureDetector(
                      onLongPressStart: (_) => _startListening(),
                      onLongPressEnd: (_) => _stopListening(),
                      child: AnimatedScale(
                        scale: _isListening ? 1.15 : 1.0,
                        duration: const Duration(milliseconds: 150),
                        child: Container(
                          width: 85, height: 85,
                          decoration: BoxDecoration(
                            color: _isListening ? Colors.red : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 15)],
                          ),
                          child: Icon(_isListening ? Icons.mic : Icons.mic_none, size: 40, color: _isListening ? Colors.white : Colors.black),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_isChecking)
            Container(
              color: Colors.black45,
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                    SizedBox(height: 20),
                    Text('Đang xác thực quyền truy cập...', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _navBtn(IconData icon, String label, VoidCallback? onTap) {
    bool isOff = onTap == null;
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 55, color: isOff ? Colors.grey[300] : Colors.black),
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: isOff ? Colors.grey[300] : Colors.black)),
        ],
      ),
    );
  }
}
