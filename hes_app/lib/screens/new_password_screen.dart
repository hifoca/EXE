import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';

class NewPasswordScreen extends StatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  State<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends State<NewPasswordScreen> {
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // 2. THEO DÕI: Mở màn hình đặt mật khẩu mới
    Posthog().capture(eventName: 'new_password_screen_viewed');
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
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
              const Text('Mật khẩu mới', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primary)),
              const SizedBox(height: 10),
              const Text('Vui lòng thiết lập mật khẩu mới cho tài khoản của bạn.', style: TextStyle(color: AppColors.textGrey, fontSize: 16)),
              const SizedBox(height: 40),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Mật khẩu mới',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _confirmPasswordController,
                obscureText: _obscurePassword,
                decoration: const InputDecoration(
                  hintText: 'Xác nhận mật khẩu mới',
                  prefixIcon: Icon(Icons.lock_reset_outlined),
                ),
              ),
              const SizedBox(height: 30),
              authProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: () async {
                        final pass = _passwordController.text.trim();
                        final confirm = _confirmPasswordController.text.trim();
                        if (pass.isEmpty || pass.length < 6) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mật khẩu phải có ít nhất 6 ký tự')));
                          return;
                        }
                        if (pass != confirm) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Mật khẩu xác nhận không khớp')));
                          return;
                        }

                        // 3. THEO DÕI: Nhấn nút cập nhật mật khẩu
                        Posthog().capture(eventName: 'new_password_submit_clicked');

                        final success = await authProvider.updateNewPassword(pass);
                        if (success && mounted) {
                          _showSuccessDialog();
                        } else if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(authProvider.errorMessage ?? 'Lỗi cập nhật mật khẩu')));
                        }
                      },
                      child: const Text('CẬP NHẬT MẬT KHẨU'),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Icon(Icons.check_circle_outline, size: 60, color: Colors.green),
        content: const Text('Mật khẩu của bạn đã được thay đổi thành công. Vui lòng đăng nhập lại.', textAlign: TextAlign.center),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
            },
            child: const Text('ĐĂNG NHẬP'),
          )
        ],
      ),
    );
  }
}
