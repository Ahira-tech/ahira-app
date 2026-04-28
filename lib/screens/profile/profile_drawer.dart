import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_provider.dart';
import '../legal/legal_content_screen.dart';
import 'settings_screens.dart';

class ProfileDrawer extends StatelessWidget {
  const ProfileDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final user = context.select<AppProvider, ({String name, String email})>(
      (value) => (
        name: value.user?.name ?? 'Guest',
        email: value.user?.email ?? '',
      ),
    );
    final cycleLength =
        context.select<AppProvider, int>((value) => value.cycleLength);
    final reminderAlerts = context.select<AppProvider, bool>(
      (value) => value.reminderAlertsEnabled,
    );
    final waterReminders = context.select<AppProvider, bool>(
      (value) => value.waterRemindersEnabled,
    );
    final medicineReminders = context.select<AppProvider, bool>(
      (value) => value.medicineRemindersEnabled,
    );
    final periodAlerts = context.select<AppProvider, bool>(
      (value) => value.periodAlertsEnabled,
    );
    final waterTarget =
        context.select<AppProvider, int>((value) => value.waterTarget);
    final dailyQuotes = context.select<AppProvider, bool>(
      (value) => value.dailyQuotesEnabled,
    );
    final quoteRotation = context.select<AppProvider, String>(
      (value) => value.quoteRotation,
    );
    final loggingOut =
        context.select<AppProvider, bool>((value) => value.loggingOut);
    final deletingMyData =
        context.select<AppProvider, bool>((value) => value.deletingMyData);
    final deletingAccount =
        context.select<AppProvider, bool>((value) => value.deletingAccount);

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.9,
      backgroundColor: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFF8F6FF),
              Color(0xFFF4EEFF),
              Color(0xFFFFF4F8),
            ],
          ),
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(32),
            bottomLeft: Radius.circular(32),
          ),
        ),
        child: Column(
          children: [
            _header(context, user.name, user.email),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  _accordionSection(
                    keyName: 'account',
                    title: 'Account',
                    children: [
                      _item(
                        icon: Icons.person_outline_rounded,
                        title: 'Edit Profile',
                        subtitle: 'Open profile screen',
                        onTap: () => _open(
                          context,
                          const ProfileDetailsScreen(),
                        ),
                      ),
                      _item(
                        icon: Icons.badge_outlined,
                        title: 'Name & Email',
                        subtitle: '${user.name} • ${user.email}',
                        onTap: () => _open(
                          context,
                          const ProfileDetailsScreen(),
                        ),
                      ),
                      _item(
                        icon: Icons.calendar_month_rounded,
                        title: 'Period Settings',
                        subtitle: '$cycleLength days cycle',
                        onTap: () => _open(
                          context,
                          const PeriodSettingsScreen(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _accordionSection(
                    keyName: 'notifications',
                    title: 'Notifications',
                    children: [
                      _toggleItem(
                        icon: Icons.notifications_active_outlined,
                        title: 'Reminder Alerts',
                        subtitle: 'Task and event reminders',
                        value: reminderAlerts,
                        onChanged: provider.setReminderAlertsEnabled,
                      ),
                      _toggleItem(
                        icon: Icons.water_drop_outlined,
                        title: 'Water Reminders',
                        subtitle: 'Hourly hydration reminders',
                        value: waterReminders,
                        onChanged: provider.setWaterRemindersEnabled,
                      ),
                      _toggleItem(
                        icon: Icons.medication_liquid_outlined,
                        title: 'Medicine Reminders',
                        subtitle: 'Daily medicine alerts',
                        value: medicineReminders,
                        onChanged: provider.setMedicineRemindersEnabled,
                      ),
                      _toggleItem(
                        icon: Icons.favorite_border_rounded,
                        title: 'Period Alerts',
                        subtitle: 'Cycle prediction and PMS alerts',
                        value: periodAlerts,
                        onChanged: provider.setPeriodAlertsEnabled,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _accordionSection(
                    keyName: 'preferences',
                    title: 'Preferences',
                    children: [
                      _item(
                        icon: Icons.local_drink_outlined,
                        title: 'Daily Water Goal',
                        subtitle: '$waterTarget glasses/day',
                        onTap: () => _open(
                          context,
                          const WaterGoalSettingsScreen(),
                        ),
                      ),
                      _toggleItem(
                        icon: Icons.format_quote_rounded,
                        title: 'Daily Quotes',
                        subtitle: 'Show quote on Home tab',
                        value: dailyQuotes,
                        onChanged: provider.setDailyQuotesEnabled,
                      ),
                      _dropdownItem(
                        icon: Icons.sync_alt_rounded,
                        title: 'Quote Rotation',
                        subtitle: 'Daily or weekly rotation',
                        value: quoteRotation,
                        onChanged: (value) {
                          if (value != null) {
                            provider.setQuoteRotation(value);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _accordionSection(
                    keyName: 'legal',
                    title: 'About & Legal',
                    children: [
                      _item(
                        icon: Icons.info_outline_rounded,
                        title: 'About Ahira',
                        subtitle: 'App information',
                        onTap: () => _open(
                          context,
                          const LegalContentScreen(
                            title: 'About Ahira',
                            assetPath: 'assets/legal/Ahira_About.txt',
                          ),
                        ),
                      ),
                      _item(
                        icon: Icons.privacy_tip_outlined,
                        title: 'Privacy Policy',
                        subtitle: 'How your data is handled',
                        onTap: () => _open(
                          context,
                          const LegalContentScreen(
                            title: 'Privacy Policy',
                            assetPath: 'assets/legal/Ahira_Privacy_Policy.txt',
                          ),
                        ),
                      ),
                      _item(
                        icon: Icons.rule_rounded,
                        title: 'Terms of Service',
                        subtitle: 'Rules and responsibilities',
                        onTap: () => _open(
                          context,
                          const LegalContentScreen(
                            title: 'Terms of Service',
                            assetPath:
                                'assets/legal/Ahira_Terms_of_Service.txt',
                          ),
                        ),
                      ),
                      _item(
                        icon: Icons.warning_amber_rounded,
                        title: 'Disclaimer',
                        subtitle: 'Important usage notice',
                        onTap: () => _open(
                          context,
                          const LegalContentScreen(
                            title: 'Disclaimer',
                            assetPath: 'assets/legal/Ahira_Disclaimer.txt',
                          ),
                        ),
                      ),
                      _item(
                        icon: Icons.groups_rounded,
                        title: 'Community Guidelines',
                        subtitle: 'Respectful behavior policy',
                        onTap: () => _open(
                          context,
                          const LegalContentScreen(
                            title: 'Community Guidelines',
                            assetPath:
                                'assets/legal/Ahira_Community_Guidelines.txt',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _section('ACTIONS'),
                  _item(
                    icon: Icons.logout_rounded,
                    title: 'Logout',
                    subtitle: 'Sign out of your account',
                    loading: loggingOut,
                    onTap: () => _confirmLogout(context, provider),
                  ),
                  _item(
                    icon: Icons.cleaning_services_outlined,
                    title: 'Delete My Data',
                    subtitle: 'Erase reminders, logs, and local app data',
                    danger: true,
                    loading: deletingMyData,
                    onTap: () => _confirmDeleteMyData(context, provider),
                  ),
                  _item(
                    icon: Icons.delete_forever_rounded,
                    title: 'Delete My Account',
                    subtitle: 'Permanent account deletion',
                    danger: true,
                    loading: deletingAccount,
                    onTap: () => _confirmDeleteAccount(context, provider),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, String name, String email) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 42, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF6C3FCE), Color(0xFF9563F0), Color(0xFFF472B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(topLeft: Radius.circular(32)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.22),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.24),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.5),
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    name.trim().isEmpty ? 'A' : name.trim()[0].toUpperCase(),
                    style: ahiraHeading(22, color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: ahiraHeading(18, color: Colors.white)),
                    const SizedBox(height: 2),
                    Text(
                      email,
                      style: ahiraBody(
                        12,
                        color: Colors.white.withValues(alpha: 0.82),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Premium settings panel',
            style: ahiraBody(11, color: Colors.white.withValues(alpha: 0.72)),
          ),
        ],
      ),
    );
  }

  Widget _accordionSection({
    required String keyName,
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.62),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
      ),
      child: Theme(
        data: ThemeData(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey<String>('settings_section_$keyName'),
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
          title: Text(
            title.toUpperCase(),
            style: ahiraBody(11, color: AhiraColors.primary).copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          children: children,
        ),
      ),
    );
  }

  Widget _section(String text) {
    return Container(
      margin: const EdgeInsets.only(top: 10, bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: ahiraBody(11, color: AhiraColors.primary).copyWith(
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _item({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool danger = false,
    bool loading = false,
  }) {
    return _tileShell(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        leading: _iconBox(icon, danger: danger),
        title: Text(
          title,
          style: ahiraHeading(
            14,
            color: danger ? AhiraColors.red : AhiraColors.t1,
          ),
        ),
        subtitle: Text(subtitle, style: ahiraBody(12, color: AhiraColors.t3)),
        trailing: loading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    danger ? AhiraColors.red : AhiraColors.primary,
                  ),
                ),
              )
            : Icon(
                Icons.chevron_right_rounded,
                color: danger ? AhiraColors.red : AhiraColors.t4,
              ),
        onTap: loading ? null : onTap,
      ),
    );
  }

  Widget _toggleItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return _tileShell(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        leading: _iconBox(icon),
        title: Text(title, style: ahiraHeading(14)),
        subtitle: Text(subtitle, style: ahiraBody(12, color: AhiraColors.t3)),
        trailing: Switch.adaptive(
          value: value,
          activeThumbColor: AhiraColors.primary,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _dropdownItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return _tileShell(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        leading: _iconBox(icon),
        title: Text(title, style: ahiraHeading(14)),
        subtitle: Text(subtitle, style: ahiraBody(12, color: AhiraColors.t3)),
        trailing: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            items: const [
              DropdownMenuItem(value: 'daily', child: Text('Daily')),
              DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
            ],
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  Widget _tileShell({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.95),
            const Color(0xFFF7F1FF).withValues(alpha: 0.9),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.07),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _iconBox(IconData icon, {bool danger = false}) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: danger
              ? [
                  const Color(0xFFFDECEC),
                  const Color(0xFFFFF6F6),
                ]
              : [
                  const Color(0xFFEFE5FF),
                  const Color(0xFFF8F2FF),
                ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        icon,
        color: danger ? AhiraColors.red : AhiraColors.primary,
      ),
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    AppProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Logout', style: ahiraHeading(18)),
            content: Text(
              'Are you sure you want to logout?',
              style: ahiraBody(14, color: AhiraColors.t3),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Logout'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !context.mounted) {
      return;
    }
    Navigator.pop(context);
    await provider.logout();
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    AppProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              'Delete My Account',
              style: ahiraHeading(18, color: AhiraColors.red),
            ),
            content: Text(
              'This action is permanent and cannot be undone.',
              style: ahiraBody(14, color: AhiraColors.t3),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style:
                    ElevatedButton.styleFrom(backgroundColor: AhiraColors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !context.mounted) {
      return;
    }
    Navigator.pop(context);
    await provider.deleteAccount();
  }

  Future<void> _confirmDeleteMyData(
    BuildContext context,
    AppProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(
              'Delete My Data',
              style: ahiraHeading(18, color: AhiraColors.red),
            ),
            content: Text(
              'This will erase reminders, wellness logs, and cached feeds from this app account.',
              style: ahiraBody(14, color: AhiraColors.t3),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                style:
                    ElevatedButton.styleFrom(backgroundColor: AhiraColors.red),
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Delete Data'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !context.mounted) {
      return;
    }
    Navigator.pop(context);
    await provider.deleteMyData();
  }

  void _open(BuildContext context, Widget screen) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, animation, __) => FadeTransition(
          opacity:
              CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
          child: screen,
        ),
      ),
    );
  }
}
