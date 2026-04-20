import 'package:flutter/material.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';

class VoiceStepScreen extends StatefulWidget {
  const VoiceStepScreen({super.key});

  @override
  State<VoiceStepScreen> createState() => _VoiceStepScreenState();
}

class _VoiceStepScreenState extends State<VoiceStepScreen> {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        elevation: 0,
        automaticallyImplyLeading: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: screenWidth * 0.07,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Nunito', // Đảm bảo dùng đúng font Nunito đã cài
                ),
                children: const [
                  TextSpan(text: 'HES', style: TextStyle(color: Colors.white)),
                  TextSpan(text: '+', style: TextStyle(color: AppColors.accent)),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.account_circle_outlined, color: Colors.white, size: screenWidth * 0.09),
              onPressed: () => Navigator.pushNamed(context, AppRoutes.profile),
            ),
          ],
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(30),
          ),
        ),
        toolbarHeight: 80,
      ),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.mic_none_rounded, size: 80, color: AppColors.primary),
              SizedBox(height: 20),
              Text(
                'Hướng dẫn bằng giọng nói',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 10),
              Text(
                'Nội dung các bước sơ cứu sẽ hiển thị ở đây.\n(Đang trong quá trình phát triển)',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
