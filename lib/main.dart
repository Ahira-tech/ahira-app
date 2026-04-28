import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'l10n/app_localizations.dart';
import 'providers/app_provider.dart';
import 'providers/feed_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    debugPrint('Unhandled platform error: $error');
    debugPrintStack(stackTrace: stack);
    return true;
  };

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppProvider()),
        ChangeNotifierProvider(create: (_) => FeedProvider()),
      ],
      child: const AhiraApp(),
    ),
  );
  unawaited(_initNotificationsInBackground());
}

Future<void> _initNotificationsInBackground() async {
  try {
    await NotificationService.init();
  } catch (error, stackTrace) {
    debugPrint('Notification init skipped: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

class AhiraApp extends StatelessWidget {
  const AhiraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = context.select<AppProvider, Locale>((p) => p.locale);
    return MaterialApp(
      title: 'Ahira',
      debugShowCheckedModeBanner: false,
      theme: AhiraTheme.theme,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const _RootRouter(),
      builder: (context, child) => child ?? const SizedBox.shrink(),
    );
  }
}

class _RootRouter extends StatefulWidget {
  const _RootRouter();

  @override
  State<_RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<_RootRouter> with WidgetsBindingObserver {
  bool _queuedInit = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<AppProvider>().handleLifecycleState(state);
    if (state != AppLifecycleState.resumed || !mounted) {
      return;
    }
    unawaited(context.read<AppProvider>().refreshTimeSensitiveState());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_queuedInit) {
      return;
    }
    _queuedInit = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<AppProvider>().init();
    });
  }

  @override
  Widget build(BuildContext context) {
    final loading = context.select<AppProvider, bool>((p) => p.loading);
    final isLoggedIn = context.select<AppProvider, bool>((p) => p.isLoggedIn);
    final startupIssue =
        context.select<AppProvider, String?>((p) => p.startupIssue);

    if (loading) {
      return const _SplashScreen();
    }
    if (startupIssue != null && !isLoggedIn) {
      return _StartupFallback(message: startupIssue);
    }
    return isLoggedIn ? const MainShell() : const LoginScreen();
  }
}

class _StartupFallback extends StatelessWidget {
  final String message;

  const _StartupFallback({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: ahiraSoftGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C3FCE).withValues(alpha: 0.1),
                      blurRadius: 30,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/logo_mark.png',
                      width: 64,
                      height: 64,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.favorite_rounded,
                        color: Color(0xFF6C3FCE),
                        size: 42,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      AppLocalizations.of(context).startingServer,
                      style: ahiraHeading(20),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      message,
                      style: ahiraBody(14, color: AhiraColors.t3),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () => context.read<AppProvider>().init(),
                      child: Text(AppLocalizations.of(context).retry),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashScreen extends StatefulWidget {
  const _SplashScreen();

  @override
  State<_SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<_SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entryController;
  late final AnimationController _loopController;
  late final Animation<double> _fade;
  late final Animation<double> _scale;
  late final List<_SplashParticleData> _particles;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..forward();
    _loopController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
    _fade = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _scale = Tween<double>(begin: 0.72, end: 1).animate(
      CurvedAnimation(parent: _entryController, curve: Curves.easeOutBack),
    );
    _particles = List<_SplashParticleData>.generate(18, (index) {
      final column = index % 6;
      final row = index ~/ 6;
      return _SplashParticleData(
        x: 0.12 + (column * 0.15),
        size: index.isEven ? 5 : 12,
        durationFactor: 0.75 + ((index % 5) * 0.12),
        offset: (row * 0.17) + ((index % 3) * 0.08),
        isGlow: index.isEven,
      );
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _loopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final now = DateTime.now();
    final timeLabel = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final timeEmoji = now.hour < 5
        ? '🌙'
        : now.hour < 12
            ? '🌅'
            : now.hour < 17
                ? '☀️'
                : now.hour < 20
                    ? '🌆'
                    : '🌙';

    return Scaffold(
      backgroundColor: const Color(0xFF0D0820),
      body: Stack(
        children: [
          const Positioned(
            top: -60,
            left: -40,
            child: _SplashGlow(
              size: 280,
              blur: 60,
              colors: [Color(0x738A6CFF), Colors.transparent],
            ),
          ),
          const Positioned(
            right: -30,
            bottom: -40,
            child: _SplashGlow(
              size: 220,
              blur: 60,
              colors: [Color(0x59F472B6), Colors.transparent],
            ),
          ),
          const Positioned(
            top: 260,
            right: 48,
            child: _SplashGlow(
              size: 160,
              blur: 54,
              colors: [Color(0x33FB923C), Colors.transparent],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _loopController,
                builder: (context, _) {
                  return Stack(
                    children: _particles
                        .map((particle) => _buildParticle(particle))
                        .toList(),
                  );
                },
              ),
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final side = (constraints.maxWidth * 0.8).clamp(220.0, 300.0);
                  return Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        32,
                        24,
                        32,
                        MediaQuery.of(context).padding.bottom + 40,
                      ),
                      child: FadeTransition(
                        opacity: _fade,
                        child: Column(
                          children: [
                            SizedBox(
                              width: side,
                              height: side,
                              child: AnimatedBuilder(
                                animation: _loopController,
                                builder: (context, _) {
                                  final ringWidgets = List<Widget>.generate(
                                    3,
                                    (index) {
                                      final progress = ((_loopController.value +
                                              (index * 0.25)) %
                                          1.0);
                                      final scale = 0.85 + (progress * 0.45);
                                      final opacity = 0.6 * (1 - progress);
                                      return Transform.scale(
                                        scale: scale,
                                        child: Container(
                                          width: 180 + (index * 60),
                                          height: 180 + (index * 60),
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: const Color(0x338A6CFF)
                                                  .withValues(alpha: opacity),
                                              width: 1.5,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                  ringWidgets.add(
                                    ScaleTransition(
                                      scale: _scale,
                                      child: SizedBox(
                                        width: 92,
                                        height: 92,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Container(
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                gradient: const LinearGradient(
                                                  colors: [
                                                    Color(0x408A6CFF),
                                                    Color(0x40F472B6),
                                                  ],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color:
                                                        const Color(0xB38A6CFF)
                                                            .withValues(
                                                                alpha: 0.35),
                                                    blurRadius: 18,
                                                    spreadRadius: 4,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Image.asset(
                                              'assets/images/logo_mark.png',
                                              fit: BoxFit.contain,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                  return Stack(
                                    alignment: Alignment.center,
                                    children: ringWidgets,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 16),
                            ShaderMask(
                              shaderCallback: (bounds) => const LinearGradient(
                                colors: [
                                  Color(0xFFC4A8FF),
                                  Colors.white,
                                  Color(0xFFF9A8D4),
                                ],
                              ).createShader(bounds),
                              child: Text(
                                'AHIRA',
                                style: ahiraHeading(30, color: Colors.white)
                                    .copyWith(
                                  letterSpacing: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 260),
                              child: Column(
                                children: [
                                  Text(
                                    '$timeEmoji $timeLabel',
                                    style: ahiraBody(
                                      13,
                                      color:
                                          Colors.white.withValues(alpha: 0.6),
                                    ).copyWith(letterSpacing: 0.5),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    provider.sessionWelcome,
                                    style: ahiraHeading(
                                      16,
                                      color:
                                          Colors.white.withValues(alpha: 0.95),
                                      weight: FontWeight.w700,
                                    ).copyWith(height: 1.4),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(
                                3,
                                (index) => AnimatedBuilder(
                                  animation: _loopController,
                                  builder: (context, _) {
                                    final phase = ((_loopController.value * 3) -
                                            (index * 0.2))
                                        .clamp(0.0, 1.0);
                                    final lift = phase < 0.5
                                        ? phase * 8
                                        : (1 - phase) * 8;
                                    return Transform.translate(
                                      offset: Offset(0, -lift),
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 4),
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(
                                            colors: [
                                              Color(0xFF8A6CFF),
                                              Color(0xFFF472B6),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildParticle(_SplashParticleData particle) {
    final progress =
        ((_loopController.value * particle.durationFactor) + particle.offset) %
            1.0;
    final y = 1 - progress;
    final opacity = progress < 0.12
        ? progress / 0.12
        : progress > 0.84
            ? (1 - progress) / 0.16
            : 0.9;
    return Align(
      alignment: Alignment((particle.x * 2) - 1, (y * 2) - 1),
      child: Opacity(
        opacity: opacity.clamp(0.0, 1.0),
        child: particle.isGlow
            ? Container(
                width: particle.size,
                height: particle.size,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x99C4B5FD),
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x668A6CFF),
                      blurRadius: 10,
                    ),
                  ],
                ),
              )
            : Text(
                particle.offset > 0.3 ? '✨' : '💜',
                style: TextStyle(fontSize: particle.size),
              ),
      ),
    );
  }
}

class _SplashGlow extends StatelessWidget {
  final double size;
  final double blur;
  final List<Color> colors;

  const _SplashGlow({
    required this.size,
    required this.blur,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: colors),
        ),
        foregroundDecoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: colors.first,
              blurRadius: blur,
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashParticleData {
  final double x;
  final double size;
  final double durationFactor;
  final double offset;
  final bool isGlow;

  const _SplashParticleData({
    required this.x,
    required this.size,
    required this.durationFactor,
    required this.offset,
    required this.isGlow,
  });
}
