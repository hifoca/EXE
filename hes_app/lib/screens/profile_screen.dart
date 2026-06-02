import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart'; // 1. Import PostHog
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/provider/auth_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  void _showMedicalDisclaimer(BuildContext context) {
    // 2. THEO DÕI: Người dùng xem Miễn trừ trách nhiệm
    Posthog().capture(eventName: 'profile_disclaimer_viewed');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange, size: 28),
            SizedBox(width: 10),
            Text('Lưu ý y tế', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Thông tin được cung cấp bởi HES chỉ mang tính chất tham khảo và hướng dẫn giáo dục.',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
              ),
              SizedBox(height: 15),
              Text('• Ứng dụng này không thay thế cho lời khuyên, chẩn đoán hoặc điều trị y tế chuyên nghiệp.'),
              SizedBox(height: 8),
              Text('• Trong mọi tình huống khẩn cấp, hãy luôn gọi ngay cho số cấp cứu địa phương (như 115) trước khi thực hiện bất kỳ thao tác nào.'),
              SizedBox(height: 8),
              Text('• Chúng tôi không chịu trách nhiệm về bất kỳ thiệt hại hoặc rủi ro nào phát sinh từ việc áp dụng sai các hướng dẫn trong ứng dụng.'),
              SizedBox(height: 15),
              Text(
                'Bằng việc sử dụng HES, bạn xác nhận đã hiểu và đồng ý với các điều khoản này.',
                style: TextStyle(fontStyle: FontStyle.italic, color: Colors.grey),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('ĐÃ HIỂU', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final profile = authProvider.userProfile;
    final size = MediaQuery.of(context).size;

    // 3. THEO DÕI: Khi mở màn hình Profile
    Posthog().capture(eventName: 'profile_screen_viewed');

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('HỒ SƠ CỦA TÔI', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        elevation: 0.5,
      ),
      body: authProvider.isLoading
          ? const Center(child: CircularProgressIndicator())
          : profile == null
              ? _buildErrorState(context, authProvider)
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
                  child: Column(
                    children: [
                      Center(
                        child: Stack(
                          children: [
                            CircleAvatar(
                              radius: 60,
                              backgroundColor: AppColors.primary.withOpacity(0.1),
                              child: const Icon(Icons.person_rounded, size: 80, color: AppColors.primary),
                            ),
                            Positioned(
                              bottom: 0, right: 0,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: const Icon(Icons.check_circle, color: Colors.green, size: 28),
                              ),
                            )
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(profile.fullname, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                      Text(profile.email, style: const TextStyle(color: Colors.grey, fontSize: 16)),
                      const SizedBox(height: 40),
                      Row(
                        children: [
                          _buildStatCard('Điểm HES', profile.totalPoints.toString(), Icons.stars_rounded, Colors.amber),
                          const SizedBox(width: 15),
                          _buildStatCard('Thành viên', profile.isPremium ? 'Premium' : 'Thường', Icons.verified_user_rounded, Colors.blue),
                        ],
                      ),
                      const SizedBox(height: 40),
                      _buildMenuItem(Icons.info_outline_rounded, 'Về chúng tôi', onTap: () {}),
                      _buildMenuItem(Icons.policy_rounded, 'Miễn trừ trách nhiệm y tế', onTap: () => _showMedicalDisclaimer(context)),
                      const SizedBox(height: 40),
                      ElevatedButton.icon(
                        onPressed: () async {
                          await authProvider.signOut();
                          if (context.mounted) {
                            Navigator.of(context).pushNamedAndRemoveUntil('/onboarding', (route) => false);
                          }
                        },
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text('ĐĂNG XUẤT'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent.withOpacity(0.1),
                          foregroundColor: Colors.redAccent,
                          elevation: 0,
                          side: const BorderSide(color: Colors.redAccent, width: 1),
                          minimumSize: Size(double.infinity, size.height * 0.07),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 10),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, {VoidCallback? onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.01), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, AuthProvider auth) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline_rounded, size: 80, color: Colors.grey),
          const SizedBox(height: 20),
          const Text('Không thể tải thông tin hồ sơ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => auth.fetchUserProfile(auth.user?.id ?? ''),
            child: const Text('THỬ LẠI'),
          )
        ],
      ),
    );
  }
}
