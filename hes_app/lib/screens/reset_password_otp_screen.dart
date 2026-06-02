import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';

class ResetPasswordOTPScreen extends StatefulWidget {
  final String email;
  const ResetPasswordOTPScreen({super.key, required this.email});

  @override
  State<ResetPasswordOTPScreen> createState() => _ResetPasswordOTPScreenState();
}

class _ResetPasswordOTPScreenState extends State<ResetPasswordOTPScreen> {
  final _otpController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // THEO DÕI: Người dùng vào màn hình nhập OTP khôi phục
    Posthog().capture(eventName: 'reset_password_otp_viewed');
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent, 
        elevation: 0, 
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.primary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: size.width * 0.08),
          child: Column(
            children: [
              const SizedBox(height: 20),
              const Icon(Icons.security_rounded, size: 80, color: AppColors.primary),
              const SizedBox(height: 20),
              const Text(
                'Xác thực khôi phục', 
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.primary)
              ),
              const SizedBox(height: 15),
              Text(
                'Nhập mã 6 số đã được gửi đến:\n${widget.email}', 
                textAlign: TextAlign.center, 
                style: const TextStyle(color: AppColors.textGrey, height: 1.5)
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _otpController,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 6,
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, letterSpacing: 10),
                decoration: InputDecoration(
                  hintText: '------', 
                  counterText: '',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 30),
              if (authProvider.isLoading)
                const CircularProgressIndicator()
              else
                ElevatedButton(
                  onPressed: () async {
                    final token = _otpController.text.trim();
                    if (token.length < 6) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Vui lòng nhập đủ 6 số')),
                      );
                      return;
                    }
                    
                    final success = await authProvider.verifyResetOTP(widget.email, token);
                    
                    if (!mounted) return;

                    if (success) {
                      Navigator.pushNamed(context, AppRoutes.newPassword);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(authProvider.errorMessage ?? 'Mã xác thực không đúng'),
                          backgroundColor: AppColors.accent,
                        ),
                      );
                    }
                  },
                  child: const Text('XÁC THỰC'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
