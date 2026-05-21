import 'package:flutter/material.dart';
import 'package:hes_app/screens/onboarding_screen.dart';
import 'package:hes_app/screens/login_screen.dart';
import 'package:hes_app/screens/signup_screen.dart';
import 'package:hes_app/widgets/main_layout.dart';
import 'package:hes_app/screens/profile_screen.dart';
import 'package:hes_app/screens/nearby_hospitals_screen.dart';
import 'package:hes_app/screens/voice_step_screen.dart';
import 'package:hes_app/screens/subscription_screen.dart';

class AppRoutes {
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String hospitals = '/hospitals';
  static const String voiceStep = '/voice-step';
  static const String subscription = '/subscription-pack'; // Đổi tên route cho đúng ý bạn

  static Map<String, WidgetBuilder> get routes => {
    onboarding: (context) => const OnboardingScreen(),
    login: (context) => const LoginScreen(),
    signup: (context) => const SignUpScreen(),
    home: (context) => const MainLayout(),
    profile: (context) => const ProfileScreen(),
    hospitals: (context) => const NearbyHospitalsScreen(),
    voiceStep: (context) => const VoiceStepScreen(),
    subscription: (context) => const SubscriptionScreen(),
  };
}
