import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:provider/provider.dart';
import 'package:posthog_flutter/posthog_flutter.dart';
import 'package:hes_app/config/supabase_config.dart';
import 'package:hes_app/config/theme.dart';
import 'package:hes_app/config/routes.dart';
import 'package:hes_app/provider/auth_provider.dart';
import 'package:hes_app/provider/ai_provider.dart';
import 'package:hes_app/provider/affiliate_provider.dart';
import 'package:hes_app/provider/voice_ai_provider.dart';
import 'package:hes_app/provider/learning_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Load môi trường
  await dotenv.load(fileName: ".env");

  // 2. Khởi tạo Supabase
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  // 3. THIẾT LẬP POSTHOG (QUAN TRỌNG ĐỂ TÍNH DAU/MAU CHÍNH XÁC)
  final session = Supabase.instance.client.auth.currentSession;
  
  if (session != null) {
    // Nếu người dùng đã đăng nhập từ trước, định danh họ ngay khi vừa mở App
    // Việc này giúp PostHog biết "ai là ai" ngay từ giây đầu tiên app chạy, đảm bảo DAU/MAU chuẩn xác
    Posthog().identify(userId: session.user.id);
    Posthog().capture(eventName: 'app_opened_authenticated');
  } else {
    Posthog().capture(eventName: 'app_opened_anonymous');
  }

  // 4. KIỂM TRA ROUTE BẮT ĐẦU
  final String startRoute = session != null ? AppRoutes.home : AppRoutes.onboarding;

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AIProvider()),
        ChangeNotifierProvider(create: (_) => AffiliateProvider()),
        ChangeNotifierProvider(create: (_) => VoiceAIProvider()),
        ChangeNotifierProvider(create: (_) => LearningProvider()),
      ],
      child: MyApp(initialRoute: startRoute),
    ),
  );
}

class MyApp extends StatelessWidget {
  final String initialRoute;
  const MyApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'HES App',
      theme: AppTheme.lightTheme,
      initialRoute: initialRoute,
      routes: AppRoutes.routes,
      // 5. TỰ ĐỘNG THEO DÕI CHUYỂN MÀN HÌNH (Cơ sở để PostHog tính Retention và MAU)
      navigatorObservers: [
        PosthogObserver(),
      ],
    );
  }
}
