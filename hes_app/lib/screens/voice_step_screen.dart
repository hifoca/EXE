import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; 
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/provider/voice_ai_provider.dart';

class VoiceStepScreen extends StatefulWidget {
  const VoiceStepScreen({super.key});

  @override
  State<VoiceStepScreen> createState() => _VoiceStepScreenState();
}

class _VoiceStepScreenState extends State<VoiceStepScreen> with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  late FlutterTts _tts;
  bool _isListening = false;
  String _recognizedText = 'Nhấn giữ Mic và nói tình huống khẩn cấp...';
  
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _tts = FlutterTts();
    _initVoice();
    
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );

    // THEO DÕI: Người dùng mở màn hình Voice AI
    Posthog().capture(eventName: 'voice_ai_screen_opened');
  }

  Future<void> _initVoice() async {
    await _tts.setLanguage("vi-VN");
    await _tts.setSpeechRate(0.6);
  }

  @override
  void dispose() {
    _tts.stop();
    _speech.stop();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _speak(String text) async {
    if (text.isNotEmpty) {
      await _tts.stop();
      String cleanText = text.replaceAll(RegExp(r'[\r\n\t]+'), ' ').trim();
      await _tts.speak(cleanText);
    }
  }

  void _handleNextStep() {
    final vp = Provider.of<VoiceAIProvider>(context, listen: false);
    if (vp.currentStepIndex < vp.steps.length - 1) {
      vp.nextStep();
      _speak("Bước ${vp.currentStepIndex + 1}: ${vp.steps[vp.currentStepIndex].stepDescription}");
    } else {
      _speak("Đây là bước cuối cùng của quy trình sơ cứu này.");
    }
  }

  void _startListening() async {
    HapticFeedback.mediumImpact(); // Rung phản hồi
    await _tts.stop();
    
    bool available = await _speech.initialize(
      onStatus: (status) => debugPrint('STT Status: $status'),
      onError: (error) => debugPrint('STT Error: $error'),
    );

    if (available) {
      setState(() {
        _isListening = true;
        _recognizedText = 'HES đang nghe... Hãy nói đi';
      });
      _pulseController.repeat();

      // THEO DÕI: Bắt đầu nhận diện giọng nói
      Posthog().capture(eventName: 'voice_recognition_started');

      await _speech.listen(
        localeId: "vi-VN",
        onResult: (result) {
          if (mounted) {
            setState(() => _recognizedText = result.recognizedWords);
          }
        },
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Không thể truy cập Mic. Hãy cấp quyền trong cài đặt!')),
        );
      }
    }
  }

  void _stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _pulseController.stop();
      if (mounted) {
        setState(() => _isListening = false);
      }

      // THEO DÕI: Kết thúc nhận diện giọng nói
      Posthog().capture(
        eventName: 'voice_recognition_finished',
        properties: {'final_text': _recognizedText},
      );

      if (_recognizedText.isNotEmpty && _recognizedText != 'HES đang nghe... Hãy nói đi') {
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
          text: const TextSpan(
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, fontFamily: 'Nunito'),
            children: [
              TextSpan(text: 'HES', style: TextStyle(color: Colors.white)),
              TextSpan(text: '+', style: TextStyle(color: Colors.red)),
            ],
          ),
        ),
        centerTitle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(30))),
        toolbarHeight: 65,
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 15),
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: _isListening ? Colors.red.withValues(alpha: 0.05) : Colors.transparent,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isListening) ...[
                        const _BlinkingDot(),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          _recognizedText, 
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15, 
                            fontWeight: _isListening ? FontWeight.bold : FontWeight.normal,
                            color: _isListening ? Colors.red : Colors.grey[600]
                          )
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    constraints: BoxConstraints(maxHeight: size.height * 0.22),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: Colors.grey[200]!),
                      image: (vp.steps.isNotEmpty && vp.steps[vp.currentStepIndex].imageUrl != null)
                        ? DecorationImage(image: NetworkImage(vp.steps[vp.currentStepIndex].imageUrl!), fit: BoxFit.contain)
                        : null,
                    ),
                    child: (vp.steps.isEmpty || vp.steps[vp.currentStepIndex].imageUrl == null)
                      ? const Icon(Icons.spatial_audio_off_rounded, size: 70, color: Colors.grey)
                      : null,
                  ),
                ),

                if (vp.steps.isNotEmpty) ...[
                  const SizedBox(height: 15),
                  Text(
                    "BƯỚC ${vp.currentStepIndex + 1} / ${vp.steps.length}",
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: AppColors.primary, letterSpacing: 1.2),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    flex: 4,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Text(
                          vp.steps[vp.currentStepIndex].stepDescription,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700, height: 1.4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _navBtn(Icons.arrow_circle_left_rounded, "QUAY LẠI", vp.currentStepIndex > 0 ? () {
                        vp.previousStep();
                        _speak(vp.steps[vp.currentStepIndex].stepDescription);
                      } : null),
                      _navBtn(Icons.arrow_circle_right_rounded, "TIẾP THEO", _handleNextStep),
                    ],
                  ),
                ] else ...[
                  const Spacer(),
                ],
                const SizedBox(height: 130),
              ],
            ),
          ),
          
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(height: 80, color: AppColors.primary),
          ),

          Positioned(
            bottom: 35,
            left: 0, right: 0,
            child: Center(
              child: GestureDetector(
                onLongPressStart: (_) => _startListening(),
                onLongPressEnd: (_) => _stopListening(),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Hãy nhấn và GIỮ để nói!'), duration: Duration(seconds: 1), behavior: SnackBarBehavior.floating),
                  );
                },
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_isListening)
                      _RippleAnimation(controller: _pulseController),
                    
                    AnimatedScale(
                      scale: _isListening ? 1.2 : 1.0,
                      duration: const Duration(milliseconds: 150),
                      child: Container(
                        width: 85, height: 80,
                        decoration: BoxDecoration(
                          color: _isListening ? Colors.red : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: _isListening ? Colors.red.withValues(alpha: 0.5) : Colors.black26,
                              blurRadius: _isListening ? 25 : 15,
                              spreadRadius: _isListening ? 5 : 0,
                            )
                          ],
                        ),
                        child: Icon(
                          _isListening ? Icons.mic_rounded : Icons.mic_none_rounded, 
                          size: 42, 
                          color: _isListening ? Colors.white : Colors.black
                        ),
                      ),
                    ),
                  ],
                ),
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
          Icon(icon, size: 55, color: isOff ? Colors.grey[300] : AppColors.primary),
          Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: isOff ? Colors.grey[300] : Colors.black87)),
        ],
      ),
    );
  }
}

class _BlinkingDot extends StatefulWidget {
  const _BlinkingDot();
  @override
  State<_BlinkingDot> createState() => _BlinkingDotState();
}

class _BlinkingDotState extends State<_BlinkingDot> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 500))..repeat(reverse: true);
  }
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _controller, child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)));
  }
}

class _RippleAnimation extends StatelessWidget {
  final AnimationController controller;
  const _RippleAnimation({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        return Container(
          width: 80 + (controller.value * 60),
          height: 80 + (controller.value * 60),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.red.withValues(alpha: 1 - controller.value),
          ),
        );
      },
    );
  }
}
