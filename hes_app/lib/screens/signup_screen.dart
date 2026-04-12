import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/provider/auth_provider.dart';
import 'package:hes_app/widgets/main_layout.dart';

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
    final double screenHeight = size.height;
    final authProvider = Provider.of<AuthProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.primary, size: screenWidth * 0.07),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tạo tài khoản',
                style: TextStyle(
                  fontSize: screenWidth * 0.085,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                ),
              ),
              SizedBox(height: screenHeight * 0.01),
              Text(
                'Tham gia cộng đồng HES để cùng bảo vệ sự sống.',
                style: TextStyle(
                  fontSize: screenWidth * 0.042,
                  color: AppColors.textGrey,
                ),
              ),
              SizedBox(height: screenHeight * 0.04),
              
              _buildInputLabel('Họ và tên', screenWidth),
              SizedBox(height: screenHeight * 0.01),
              TextField(
                controller: _fullnameController,
                style: TextStyle(fontSize: screenWidth * 0.045),
                decoration: const InputDecoration(
                  hintText: 'Nhập họ tên của bạn',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              
              SizedBox(height: screenHeight * 0.02),
              
              _buildInputLabel('Email', screenWidth),
              SizedBox(height: screenHeight * 0.01),
              TextField(
                controller: _emailController,
                style: TextStyle(fontSize: screenWidth * 0.045),
                decoration: const InputDecoration(
                  hintText: 'Nhập email của bạn',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              
              SizedBox(height: screenHeight * 0.02),
              
              _buildInputLabel('Mật khẩu', screenWidth),
              SizedBox(height: screenHeight * 0.01),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: TextStyle(fontSize: screenWidth * 0.045),
                decoration: InputDecoration(
                  hintText: 'Nhập mật khẩu',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: AppColors.textGrey,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              
              SizedBox(height: screenHeight * 0.02),
              
              _buildInputLabel('Xác nhận mật khẩu', screenWidth),
              SizedBox(height: screenHeight * 0.01),
              TextField(
                controller: _confirmPasswordController,
                obscureText: _obscurePassword,
                style: TextStyle(fontSize: screenWidth * 0.045),
                decoration: const InputDecoration(
                  hintText: 'Nhập lại mật khẩu',
                  prefixIcon: Icon(Icons.lock_reset_outlined),
                ),
              ),
              
              SizedBox(height: screenHeight * 0.05),
              
              authProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: () async {
                        final fullname = _fullnameController.text.trim();
                        final email = _emailController.text.trim();
                        final password = _passwordController.text.trim();
                        final confirmPassword = _confirmPasswordController.text.trim();

                        if (fullname.isEmpty || email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
                          _showSnackBar('Vui lòng điền đầy đủ thông tin');
                          return;
                        }

                        if (password != confirmPassword) {
                          _showSnackBar('Mật khẩu xác nhận không khớp');
                          return;
                        }

                        final success = await authProvider.signUp(email, password, fullname);
                        if (success && mounted) {
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => const MainLayout()),
                            (route) => false,
                          );
                        } else if (mounted && authProvider.errorMessage != null) {
                          _showSnackBar(authProvider.errorMessage!);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, screenHeight * 0.075),
                      ),
                      child: Text('ĐĂNG KÝ', style: TextStyle(fontSize: screenWidth * 0.045)),
                    ),
              
              SizedBox(height: screenHeight * 0.03),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Đã có tài khoản?', style: TextStyle(fontSize: screenWidth * 0.038)),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Đăng nhập',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: screenWidth * 0.038,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: screenHeight * 0.05),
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

  Widget _buildInputLabel(String label, double screenWidth) {
    return Text(
      label,
      style: TextStyle(
        fontWeight: FontWeight.bold,
        color: AppColors.textDark,
        fontSize: screenWidth * 0.04,
      ),
    );
  }
}
