import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/app_provider.dart';
import 'chat/chat_screen.dart';
import 'feeds/feeds_screen.dart';
import 'home/home_screen.dart';
import 'planner/planner_screen.dart';
import 'profile/profile_drawer.dart';
import 'secret/password_screen.dart';
import 'secret/tap_detector.dart';
import 'wellness/wellness_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final List<int> _history = [0];
  final Map<int, Widget> _screenCache = {};
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _buildScreenForTab(_tab);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final pendingTab =
          context.read<AppProvider>().consumePendingNotificationTab();
      if (pendingTab == null || pendingTab < 0 || pendingTab > 4) {
        return;
      }
      _selectTab(pendingTab);
    });
  }

  Widget _buildScreenForTab(int index) {
    return _screenCache.putIfAbsent(index, () {
      switch (index) {
        case 0:
          return const HomeScreen();
        case 1:
          return const ChatScreen();
        case 2:
          return const PlannerScreen();
        case 3:
          return const WellnessScreen();
        case 4:
          return const FeedsScreen();
        default:
          return const SizedBox.shrink();
      }
    });
  }

  Future<bool> _handleBack() async {
    if (_history.length > 1) {
      _history.removeLast();
      setState(() => _tab = _history.last);
      return false;
    }
    return true;
  }

  void _selectTab(int index) {
    if (_tab == index) {
      return;
    }
    if (_tab == 1 && index != 1) {
      unawaited(context.read<AppProvider>().closePrivateChatSession());
    }
    _buildScreenForTab(index);
    setState(() {
      _tab = index;
      _history.removeWhere((item) => item == index);
      _history.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final userInitial = context.select<AppProvider, String>((provider) {
      final name = provider.user?.name ?? '';
      if (name.trim().isEmpty) {
        return 'H';
      }
      return name.trim()[0].toUpperCase();
    });
    final loc = AppLocalizations.of(context);
    final tabs = [
      _NavTabData(label: loc.home, icon: Icons.home_rounded),
      const _NavTabData(
          label: 'Ahira', icon: Icons.chat_bubble_outline_rounded),
      _NavTabData(label: loc.planner, icon: Icons.calendar_month_rounded),
      _NavTabData(label: loc.wellness, icon: Icons.favorite_rounded),
      const _NavTabData(label: 'Feeds', icon: Icons.auto_awesome_rounded),
    ];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) {
          return;
        }
        final navigator = Navigator.of(context);
        final allowPop = await _handleBack();
        if (allowPop && mounted) {
          navigator.maybePop();
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        endDrawer: const ProfileDrawer(),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFEDE8FF),
                Color(0xFFF9EEF8),
                Color(0xFFFFF4EE),
              ],
            ),
          ),
          child: Column(
            children: [
              _ShellHeader(
                userInitial: userInitial,
                onSettingsTap: () => _scaffoldKey.currentState?.openEndDrawer(),
                enableSecretTap: _tab == 0,
              ),
              Expanded(
                child: IndexedStack(
                  index: _tab,
                  children: List.generate(
                    5,
                    (index) => _screenCache[index] ?? const SizedBox.shrink(),
                  ),
                ),
              ),
              _BottomTabs(
                currentIndex: _tab,
                tabs: tabs,
                onTap: _selectTab,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellHeader extends StatelessWidget {
  final String userInitial;
  final VoidCallback onSettingsTap;
  final bool enableSecretTap;

  const _ShellHeader({
    required this.userInitial,
    required this.onSettingsTap,
    required this.enableSecretTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1EEFF).withValues(alpha: 0.92),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.92),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
          child: Row(
            children: [
              TapDetector(
                enabled: enableSecretTap,
                onTriggered: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const PasswordScreen(),
                    ),
                  );
                },
                child: Image.asset(
                  'assets/images/logo_mark.png',
                  width: 34,
                  height: 34,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: ahiraGradient,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              ShaderMask(
                shaderCallback: (bounds) => ahiraGradient.createShader(bounds),
                child: Text(
                  'AHIRA',
                  style: ahiraHeading(22, color: Colors.white).copyWith(
                    letterSpacing: 4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onSettingsTap,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFC4A8FF), Color(0xFFF4A1D3)],
                    ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AhiraColors.primary.withValues(alpha: 0.2),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AhiraColors.primary.withValues(alpha: 0.22),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      userInitial,
                      style: ahiraHeading(20, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTabs extends StatelessWidget {
  final int currentIndex;
  final List<_NavTabData> tabs;
  final ValueChanged<int> onTap;

  const _BottomTabs({
    required this.currentIndex,
    required this.tabs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, 8, 12, bottomInset > 0 ? 8 : 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white.withValues(alpha: 0.92)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6C3FCE).withValues(alpha: 0.1),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: List.generate(tabs.length, (index) {
              final selected = currentIndex == index;
              final item = tabs[index];
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => onTap(index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: selected
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFFF1E8FF),
                                    Color(0xFFFFEFF8),
                                  ],
                                )
                              : null,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: selected
                              ? [
                                  BoxShadow(
                                    color: AhiraColors.primary
                                        .withValues(alpha: 0.08),
                                    blurRadius: 12,
                                    offset: const Offset(0, 5),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              width: selected ? 36 : 30,
                              height: selected ? 36 : 30,
                              decoration: BoxDecoration(
                                gradient: selected ? ahiraGradient : null,
                                color:
                                    selected ? null : const Color(0xFFF8F5FF),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                item.icon,
                                size: selected ? 20 : 18,
                                color: selected ? Colors.white : AhiraColors.t3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ahiraBody(
                                10.5,
                                color: selected
                                    ? AhiraColors.primary
                                    : AhiraColors.t4,
                              ).copyWith(
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavTabData {
  final String label;
  final IconData icon;

  const _NavTabData({
    required this.label,
    required this.icon,
  });
}
