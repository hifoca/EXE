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

  await dotenv.load(fileName: ".env");

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AIProvider()),
        ChangeNotifierProvider(create: (_) => AffiliateProvider()),
        ChangeNotifierProvider(create: (_) => VoiceAIProvider()),
        ChangeNotifierProvider(create: (_) => LearningProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, _) {
        return MaterialApp(
          // DÙNG KEY ĐỂ RESET TOÀN BỘ APP KHI ID NGƯỜI DÙNG THAY ĐỔI
          // Điều này cực kỳ quan trọng: khi xóa tài khoản, auth.user trở thành null, 
          // key thay đổi -> Flutter hủy sạch stack cũ và tạo lại App mới từ đầu.
          key: ValueKey(auth.user?.id),
          debugShowCheckedModeBanner: false,
          title: 'HES App',
          theme: AppTheme.lightTheme,
          // Home tự động quyết định màn hình chính dựa trên trạng thái Auth thực tế
          home: auth.user != null 
              ? AppRoutes.routes[AppRoutes.home]!(context)
              : AppRoutes.routes[AppRoutes.onboarding]!(context),
          routes: AppRoutes.routes,
          navigatorObservers: [
            PosthogObserver(),
          ],
        );
      },
    );
  }
}
