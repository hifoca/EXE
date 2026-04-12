import 'package:flutter/material.dart';
import 'package:hes_app/config/theme.dart';

class NearbyHospitalsScreen extends StatelessWidget {
  const NearbyHospitalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;

    return Scaffold(
      appBar: AppBar(
        title: Text('Bệnh viện gần nhất', style: TextStyle(fontSize: screenWidth * 0.05)),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
      body: const Center(
        child: Text('Bản đồ tra cứu bệnh viện sẽ hiển thị ở đây'),
      ),
    );
  }
}
