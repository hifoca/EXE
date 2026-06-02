import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';

class VerifyEmailScreen extends StatefulWidget {
  final String email;
  final String fullname;

  const VerifyEmailScreen({super.key, required this.email, required this.fullname});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final _otpController = TextEditingController();

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Icon(Icons.check_circle_outline, size: 60, color: Colors.green),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Xác thực thành công!', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            Text('Tài khoản của bạn đã được kích hoạt. Hãy đăng nhập để bắt đầu sứ mệnh cứu hộ.', textAlign: TextAlign.center),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context); // Đóng dialog
              Navigator.pushNamedAndRemoveUntil(context, AppRoutes.login, (route) => false);
            },
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 50)),
            child: const Text('ĐĂNG NHẬP NGAY'),
          ),
        ],
      ),
    );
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
              const Icon(Icons.mark_email_read_outlined, size: 80, color: AppColors.primary),
              const SizedBox(height: 20),
              const Text(
                'Nhập mã xác thực',
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.primary),
              ),
              const SizedBox(height: 15),
              Text(
                'Mã 6 số đã được gửi đến email:\n${widget.email}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textGrey, fontSize: 16, height: 1.5),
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
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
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
                    final success = await authProvider.verifyOTP(widget.email, token, widget.fullname);
                    if (success && mounted) {
                      _showSuccessDialog();
                    } else if (mounted && authProvider.errorMessage != null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(authProvider.errorMessage!), backgroundColor: AppColors.accent),
                      );
                    }
                  },
                  child: const Text('XÁC THỰC'),
                ),
              const SizedBox(height: 25),
              // NÚT GỬI LẠI MÃ: Đã thêm thông báo khi nhấn
              TextButton(
                onPressed: () async {
                  await authProvider.resendOTP(widget.email);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Mã xác thực mới đã được gửi lại vào email của bạn.'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                child: const Text(
                  'Gửi lại mã (nếu chưa nhận được)', 
                  style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
