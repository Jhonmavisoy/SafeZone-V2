import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'services/supabase_config.dart';
import 'theme/app_theme.dart';
import 'router/app_router.dart';
import 'services/theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Cargar variables de entorno antes de inicializar Supabase
  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(const SmartCommunityApp());
}

class SmartCommunityApp extends StatelessWidget {
  const SmartCommunityApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeService,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Smart Community',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.themeData,
          darkTheme: AppTheme.darkThemeData,
          themeMode: themeService.themeMode,
          routerConfig: appRouter,
        );
      },
    );
  }
}
