import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/app_provider.dart';
import 'home/home_screen.dart';
import 'chat/chat_screen.dart';
import 'planner/planner_screen.dart';
import 'wellness/wellness_screen.dart';
import 'profile/profile_drawer.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  static const List<Widget> _screens = [
    HomeScreen(),
    ChatScreen(),
    PlannerScreen(),
    WellnessScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().user;

    return Scaffold(
      key: _scaffoldKey,
      drawer: const ProfileDrawer(),

      // ── App bar ──────────────────────────────────────────
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: Container(
          decoration: BoxDecoration(
            color: AhiraColors.bg.withValues(alpha: 0.95),
            boxShadow: [
              BoxShadow(
                color: AhiraColors.primary.withValues(alpha: 0.07),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  // Logo
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      gradient: ahiraGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Center(
                      child: Text('🌸', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Brand name with gradient text
                  ShaderMask(
                    shaderCallback: (bounds) =>
                        ahiraGradient.createShader(bounds),
                    child: Text(
                      'AHIRA',
                      style: ahiraHeading(
                        20,
                        color: Colors.white,
                      ).copyWith(letterSpacing: 4),
                    ),
                  ),
                  const Spacer(),
                  // Profile button
                  GestureDetector(
                    onTap: () => _scaffoldKey.currentState?.openDrawer(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFC4A8FF), Color(0xFFF9A8D4)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AhiraColors.primary.withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          user?.name.isNotEmpty == true
                              ? user!.name[0].toUpperCase()
                              : '?',
                          style: ahiraHeading(16, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),

      // ── Screens ─────────────────────────────────────────
      body: IndexedStack(index: _tab, children: _screens),

      // ── Bottom nav ───────────────────────────────────────
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          boxShadow: [
            BoxShadow(
              color: AhiraColors.primary.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            backgroundColor: Colors.transparent,
            elevation: 0,
            selectedItemColor: AhiraColors.primary,
            unselectedItemColor: AhiraColors.t4,
            selectedLabelStyle: ahiraBody(
              10,
              color: AhiraColors.primary,
            ).copyWith(fontWeight: FontWeight.w600),
            unselectedLabelStyle: ahiraBody(10, color: AhiraColors.t4),
            type: BottomNavigationBarType.fixed,
            items: const [
              BottomNavigationBarItem(
                icon: Text('🏠', style: TextStyle(fontSize: 22)),
                activeIcon: Text('🏠', style: TextStyle(fontSize: 25)),
                label: 'Home',
              ),
              BottomNavigationBarItem(
                icon: Text('💬', style: TextStyle(fontSize: 22)),
                activeIcon: Text('💬', style: TextStyle(fontSize: 25)),
                label: 'Ahira',
              ),
              BottomNavigationBarItem(
                icon: Text('📅', style: TextStyle(fontSize: 22)),
                activeIcon: Text('📅', style: TextStyle(fontSize: 25)),
                label: 'Planner',
              ),
              BottomNavigationBarItem(
                icon: Text('❤️', style: TextStyle(fontSize: 22)),
                activeIcon: Text('❤️', style: TextStyle(fontSize: 25)),
                label: 'Wellness',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
