import 'package:flutter/material.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';

class MapIconButton extends StatelessWidget {
  const MapIconButton({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    return InkWell(
      onTap: () {
        // Áp dụng Named Route
        Navigator.pushNamed(context, AppRoutes.hospitals);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: EdgeInsets.all(screenWidth * 0.05),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Icon(
              Icons.place_rounded,
              color: Colors.redAccent,
              size: screenWidth * 0.15,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tìm bệnh viện',
            style: TextStyle(
              fontSize: screenWidth * 0.045,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
