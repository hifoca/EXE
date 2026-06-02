import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _fullnameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    // 2. THEO DÕI: Người dùng mở màn hình đăng ký
    Posthog().capture(eventName: 'signup_screen_viewed');
  }

  @override
  void dispose() {
    _fullnameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.primary, size: 24),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.08),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tạo tài khoản',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.primary, letterSpacing: -1.0),
              ),
              const SizedBox(height: 8),
              const Text(
                'Tham gia cộng đồng HES để cùng bảo vệ sự sống.',
                style: TextStyle(fontSize: 16, color: AppColors.textGrey),
              ),
              const SizedBox(height: 30),
              
              _buildInputLabel('Họ và tên'),
              const SizedBox(height: 8),
              TextField(
                controller: _fullnameController,
                decoration: const InputDecoration(hintText: 'Nhập họ tên của bạn', prefixIcon: Icon(Icons.person_outline)),
              ),
              
              const SizedBox(height: 20),
              
              _buildInputLabel('Email'),
              const SizedBox(height: 8),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(hintText: 'example@email.com', prefixIcon: Icon(Icons.email_outlined)),
                keyboardType: TextInputType.emailAddress,
              ),
              
              const SizedBox(height: 20),
              
              _buildInputLabel('Mật khẩu'),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                decoration: InputDecoration(
                  hintText: 'Nhập mật khẩu',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              
              const SizedBox(height: 20),
              
              _buildInputLabel('Xác nhận mật khẩu'),
              const SizedBox(height: 8),
              TextField(
                controller: _confirmPasswordController,
                obscureText: _obscurePassword,
                decoration: const InputDecoration(hintText: 'Nhập lại mật khẩu', prefixIcon: Icon(Icons.lock_reset_outlined)),
              ),
              
              const SizedBox(height: 35),
              
              if (authProvider.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                ElevatedButton(
                  onPressed: () async {
                    final fullname = _fullnameController.text.trim();
                    final email = _emailController.text.trim();
                    final password = _passwordController.text.trim();
                    final confirmPassword = _confirmPasswordController.text.trim();

                    if (fullname.isEmpty || email.isEmpty || password.isEmpty) {
                      _showSnackBar('Vui lòng điền đầy đủ thông tin');
                      return;
                    }
                    if (password != confirmPassword) {
                      _showSnackBar('Mật khẩu xác nhận không khớp');
                      return;
                    }

                    final success = await authProvider.signUp(email, password, fullname);
                    
                    if (success && mounted) {
                      if (authProvider.needsEmailConfirmation) {
                        Navigator.pushNamed(
                          context, 
                          AppRoutes.verifyEmail,
                          arguments: {'email': email, 'fullname': fullname},
                        );
                      } else {
                        Navigator.pushReplacementNamed(context, AppRoutes.home);
                      }
                    } else if (mounted && authProvider.errorMessage != null) {
                      _showSnackBar(authProvider.errorMessage!);
                    }
                  },
                  child: const Text('ĐĂNG KÝ'),
                ),
              
              const SizedBox(height: 30),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Đã có tài khoản? '),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Text(
                      'Đăng nhập',
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.accent),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark, fontSize: 15));
  }
}
