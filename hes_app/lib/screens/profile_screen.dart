import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/provider/auth_provider.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    final double screenHeight = size.height;
    
    final authProvider = Provider.of<AuthProvider>(context);
    final profile = authProvider.userProfile;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hồ sơ người dùng', style: TextStyle(fontSize: screenWidth * 0.05)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      body: profile == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.06, vertical: screenHeight * 0.03),
              child: Column(
                children: [
                  SizedBox(height: screenHeight * 0.02),
                  CircleAvatar(
                    radius: screenWidth * 0.15,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.person, size: screenWidth * 0.2, color: Colors.white),
                  ),
                  SizedBox(height: screenHeight * 0.03),
                  Text(
                    profile.fullname,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: screenWidth * 0.07, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: screenHeight * 0.005),
                  Text(
                    profile.email,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: screenWidth * 0.04, color: Colors.grey),
                  ),
                  SizedBox(height: screenHeight * 0.05),
                  Container(
                    padding: EdgeInsets.all(screenWidth * 0.05),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildProfileStat('Điểm tích lũy', profile.totalPoints.toString(), screenWidth),
                        _buildProfileStat('Hạng thành viên', profile.isPremium ? 'Premium' : 'Thường', screenWidth),
                      ],
                    ),
                  ),
                  SizedBox(height: screenHeight * 0.08),
                  ElevatedButton(
                    onPressed: () async {
                      await authProvider.signOut();
                      if (context.mounted) {
                        Navigator.of(context).pushNamedAndRemoveUntil('/onboarding', (route) => false);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                      minimumSize: Size(double.infinity, screenHeight * 0.07),
                    ),
                    child: Text('ĐĂNG XUẤT', style: TextStyle(fontSize: screenWidth * 0.045, fontWeight: FontWeight.bold)),
                  ),
                  SizedBox(height: screenHeight * 0.05),
                ],
              ),
            ),
    );
  }

  Widget _buildProfileStat(String label, String value, double screenWidth) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: screenWidth * 0.05, fontWeight: FontWeight.bold, color: AppColors.primary),
        ),
        SizedBox(height: screenWidth * 0.01),
        Text(
          label,
          style: TextStyle(fontSize: screenWidth * 0.035, color: Colors.grey),
        ),
      ],
    );
  }
}
