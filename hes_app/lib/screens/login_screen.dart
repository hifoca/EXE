import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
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
              SizedBox(height: screenHeight * 0.02),
              Text(
                'Sẵn sàng ứng phó!',
                style: TextStyle(
                  fontSize: screenWidth * 0.085,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: screenHeight * 0.01),
              Text(
                'Đăng nhập để tiếp tục sứ mệnh bảo vệ sự sống cùng HES',
                style: TextStyle(
                  fontSize: screenWidth * 0.045,
                  color: AppColors.textGrey,
                  height: 1.4,
                ),
              ),
              SizedBox(height: screenHeight * 0.06),
              
              _buildInputLabel('Email', screenWidth),
              SizedBox(height: screenHeight * 0.01),
              TextField(
                controller: _emailController,
                style: TextStyle(fontSize: screenWidth * 0.045),
                decoration: const InputDecoration(
                  hintText: 'example@email.com',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                keyboardType: TextInputType.emailAddress,
              ),
              
              SizedBox(height: screenHeight * 0.03),
              
              _buildInputLabel('Mật khẩu', screenWidth),
              SizedBox(height: screenHeight * 0.01),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: TextStyle(fontSize: screenWidth * 0.045),
                decoration: InputDecoration(
                  hintText: 'Nhập mật khẩu của bạn',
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
              
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {},
                  child: Text('Quên mật khẩu?', style: TextStyle(fontSize: screenWidth * 0.038)),
                ),
              ),
              
              SizedBox(height: screenHeight * 0.04),
              
              authProvider.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                      onPressed: () async {
                        final success = await authProvider.signIn(
                          _emailController.text.trim(),
                          _passwordController.text.trim(),
                        );
                        if (success && mounted) {
                          // Sử dụng Named Route
                          Navigator.pushReplacementNamed(context, AppRoutes.home);
                        } else if (mounted && authProvider.errorMessage != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(authProvider.errorMessage!),
                              backgroundColor: AppColors.accent,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, screenHeight * 0.075),
                      ),
                      child: Text('ĐĂNG NHẬP', style: TextStyle(fontSize: screenWidth * 0.045)),
                    ),
              
              SizedBox(height: screenHeight * 0.03),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Chưa có tài khoản?', style: TextStyle(fontSize: screenWidth * 0.038)),
                  TextButton(
                    onPressed: () {
                      // Sử dụng Named Route
                      Navigator.pushNamed(context, AppRoutes.signup);
                    },
                    child: Text(
                      'Đăng ký ngay',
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
