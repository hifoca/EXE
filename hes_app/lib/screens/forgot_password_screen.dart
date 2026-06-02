import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // 2. THEO DÕI: Người dùng mở màn hình Quên mật khẩu
    Posthog().capture(eventName: 'forgot_password_screen_viewed');
  }

  @override
  void dispose() {
    _emailController.dispose();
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Quên mật khẩu?', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primary)),
              const SizedBox(height: 10),
              const Text('Nhập email của bạn để nhận mã OTP khôi phục mật khẩu.', style: TextStyle(color: AppColors.textGrey, fontSize: 16)),
              const SizedBox(height: 40),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(hintText: 'example@email.com', prefixIcon: Icon(Icons.email_outlined)),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 30),
              authProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: () async {
                        final email = _emailController.text.trim();
                        if (email.isEmpty) return;
                        
                        // 3. THEO DÕI: Nhấn nút gửi yêu cầu
                        Posthog().capture(eventName: 'forgot_password_submit_clicked', properties: {'email': email});

                        final success = await authProvider.sendPasswordReset(email);
                        if (success && mounted) {
                          Navigator.pushNamed(context, AppRoutes.resetPasswordOTP, arguments: email);
                        } else if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(authProvider.errorMessage ?? 'Lỗi gửi yêu cầu')));
                        }
                      },
                      child: const Text('GỬI MÃ XÁC THỰC'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
