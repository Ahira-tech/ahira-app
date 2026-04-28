import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../providers/app_provider.dart';

class ProfileDrawer extends StatelessWidget {
  const ProfileDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    final user = prov.user;

    return Drawer(
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF8F6FF),
          borderRadius: BorderRadius.only(
            topRight: Radius.circular(28),
            bottomRight: Radius.circular(28),
          ),
        ),
        child: Column(
          children: [
            // ── Header ───────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 56, 22, 26),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF6C3FCE),
                    Color(0xFF9B6EF3),
                    Color(0xFFF472B6),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(topRight: Radius.circular(28)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.close,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 025),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.55),
                        width: 2,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        user?.name.isNotEmpty == true
                            ? user!.name[0].toUpperCase()
                            : '?',
                        style: ahiraHeading(26, color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    user?.name ?? 'Loading...',
                    style: ahiraHeading(18, color: Colors.white),
                  ),
                  Text(
                    user?.email ?? '',
                    style: ahiraBody(
                      12,
                      color: Colors.white.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),

            // ── Body ─────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                children: [
                  const _SectionTitle('Account'),
                  _DrawerItem(
                    icon: '👤',
                    label: 'Edit Profile',
                    sub: 'Name and email',
                    onTap: () => _showEditProfile(context, prov),
                  ),
                  _DrawerItem(
                    icon: '🌸',
                    label: 'Period Settings',
                    sub: 'Cycle length, start date',
                    onTap: () => Navigator.pop(context),
                  ),
                  const Divider(height: 24, color: Color(0x20B8AECE)),
                  const _SectionTitle('Notifications'),
                  const _ToggleItem(
                    icon: '🔔',
                    label: 'Reminder Alerts',
                    sub: 'Task and event reminders',
                  ),
                  const _ToggleItem(
                    icon: '💧',
                    label: 'Water Reminders',
                    sub: 'Hourly hydration nudges',
                  ),
                  const _ToggleItem(
                    icon: '💊',
                    label: 'Medicine Reminders',
                    sub: 'Daily medicine alerts',
                  ),
                  const _ToggleItem(
                    icon: '🌸',
                    label: 'Period Alerts',
                    sub: 'Cycle predictions & PMS',
                  ),
                  const Divider(height: 24, color: Color(0x20B8AECE)),
                  const _SectionTitle('Preferences'),
                  _DrawerItem(
                    icon: '🎯',
                    label: 'Daily Water Goal',
                    sub: '${prov.waterTarget} glasses per day',
                    onTap: () {},
                  ),
                  const _ToggleItem(
                    icon: '✨',
                    label: 'Daily Quotes',
                    sub: 'Motivational quote rotation',
                  ),
                  const Divider(height: 24, color: Color(0x20B8AECE)),
                  const _SectionTitle('About'),
                  _DrawerItem(
                    icon: '💜',
                    label: 'About Ahira',
                    sub: 'Version 1.0 · Always by your side',
                    onTap: () => _showAbout(context),
                  ),
                  _DrawerItem(
                    icon: '🗑',
                    label: 'Delete My Data',
                    sub: 'Wipe all server data',
                    onTap: () => _confirmDelete(context, prov),
                    danger: true,
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () async {
                      Navigator.pop(context);
                      await prov.logout();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: AhiraColors.red.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AhiraColors.red.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('🚪', style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 8),
                          Text(
                            'Sign Out',
                            style: ahiraHeading(14, color: AhiraColors.red),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditProfile(BuildContext context, AppProvider prov) {
    final nameCtrl = TextEditingController(text: prov.user?.name ?? '');
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('✏️ Edit Profile', style: ahiraHeading(18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Your Name',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: TextEditingController(text: prov.user?.email ?? ''),
              enabled: false,
              decoration: const InputDecoration(
                labelText: 'Email (cannot change)',
                prefixIcon: Icon(Icons.email_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: ahiraBody(14, color: AhiraColors.t3)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Profile updated ✅'),
                  backgroundColor: AhiraColors.primary,
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showAbout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: ahiraGradient,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: Text('🌸', style: TextStyle(fontSize: 30)),
              ),
            ),
            const SizedBox(height: 12),
            Text('Ahira', style: ahiraHeading(22)),
            Text(
              'Version 1.0 · Always by your side 💜',
              style: ahiraBody(12, color: AhiraColors.t3),
            ),
            const SizedBox(height: 16),
            ...[
              '💜  AI companion for women',
              '🌸  Period & wellness tracking',
              '📅  Smart reminders & planner',
              '💊  Medicine manager',
              '💧  Hydration tracker',
              '😊  Mood & wellness insights',
            ].map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(s, style: ahiraBody(13, color: AhiraColors.t2)),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Made with love, for every woman 🌷',
              style: ahiraBody(12, color: AhiraColors.t4),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, AppProvider prov) {
    Navigator.pop(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete My Data',
          style: ahiraHeading(18, color: AhiraColors.red),
        ),
        content: Text(
          'This will permanently delete all your reminders and sessions.\nThis cannot be undone.',
          style: ahiraBody(14, color: AhiraColors.t2),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AhiraColors.red),
            onPressed: () async {
              Navigator.pop(context);
              await prov.logout();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── Helpers ────────────────────────────────────────────────────
class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 12, 2, 4),
        child: Text(
          title.toUpperCase(),
          style: ahiraBody(
            10,
            color: AhiraColors.t4,
          ).copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2),
        ),
      );
}

class _DrawerItem extends StatelessWidget {
  final String icon, label, sub;
  final VoidCallback? onTap;
  final bool danger;
  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.sub,
    this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 2),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: danger
                      ? AhiraColors.red.withValues(alpha: 0.1)
                      : AhiraColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: ahiraHeading(
                        14,
                        color: danger ? AhiraColors.red : AhiraColors.t1,
                      ),
                    ),
                    Text(sub, style: ahiraBody(12, color: AhiraColors.t3)),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: danger
                    ? AhiraColors.red.withValues(alpha: 0.5)
                    : AhiraColors.t4,
                size: 20,
              ),
            ],
          ),
        ),
      );
}

class _ToggleItem extends StatefulWidget {
  final String icon, label, sub;
  const _ToggleItem({
    required this.icon,
    required this.label,
    required this.sub,
  });
  @override
  State<_ToggleItem> createState() => _ToggleItemState();
}

class _ToggleItemState extends State<_ToggleItem> {
  bool _on = true;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AhiraColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(widget.icon, style: const TextStyle(fontSize: 18)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.label, style: ahiraHeading(14)),
                  Text(widget.sub, style: ahiraBody(12, color: AhiraColors.t3)),
                ],
              ),
            ),
            Switch(
              value: _on,
              onChanged: (v) => setState(() => _on = v),
              activeThumbColor: AhiraColors.primary,
              activeTrackColor: AhiraColors.primary3,
            ),
          ],
        ),
      );
}
