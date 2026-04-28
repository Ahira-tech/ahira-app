import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/theme.dart';
import 'providers/app_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppProvider()..init(),
      child: const AhiraApp(),
    ),
  );
}

class AhiraApp extends StatelessWidget {
  const AhiraApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Ahira',
    debugShowCheckedModeBanner: false,
    theme: AhiraTheme.theme,
    home: const _RootRouter(),
  );
}

class _RootRouter extends StatelessWidget {
  const _RootRouter();
  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    if (prov.loading) return const _SplashScreen();
    return prov.isLoggedIn ? const MainShell() : const LoginScreen();
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: ahiraSoftGradient),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: ahiraGradient,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: AhiraColors.primary.withValues(alpha: 0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text('🌸', style: TextStyle(fontSize: 44)),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'AHIRA',
                style: ahiraHeading(30).copyWith(
                  letterSpacing: 8,
                  foreground: Paint()
                    ..shader = ahiraGradient.createShader(
                      const Rect.fromLTWH(0, 0, 160, 50),
                    ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Always by your side.',
                style: ahiraBody(
                  13,
                  color: AhiraColors.t3,
                ).copyWith(letterSpacing: 1.5),
              ),
              const SizedBox(height: 40),
              CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AhiraColors.primary.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
