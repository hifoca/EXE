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

  final session = Supabase.instance.client.auth.currentSession;
  final String startRoute = session != null ? AppRoutes.home : AppRoutes.onboarding;

  if (session != null) {
    Posthog().identify(userId: session.user.id);
  }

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
      navigatorObservers: [
        PosthogObserver(),
      ],
    );
  }
}
