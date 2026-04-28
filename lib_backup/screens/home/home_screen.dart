import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadReminders();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    final user = prov.user;
    final now = DateTime.now();
    final h = now.hour;
    final greeting = h < 12
        ? 'Good morning'
        : h < 17
        ? 'Good afternoon'
        : 'Good evening';
    final firstName = user?.name.split(' ').first ?? 'there';

    return Container(
      decoration: BoxDecoration(gradient: ahiraSoftGradient),
      child: RefreshIndicator(
        onRefresh: prov.loadReminders,
        color: AhiraColors.primary,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            // ── Summary card ───────────────────────────────
            _SummaryCard(
              greeting: '$greeting, $firstName 💜',
              date: DateFormat('EEEE, d MMMM yyyy').format(now),
              overdue: prov.overdueCount,
              today: prov.todayCount,
              upcoming: prov.upcomingCount,
            ),
            const SizedBox(height: 12),

            // ── Daily quote ────────────────────────────────
            GlassCard(
              child: Center(
                child: Text(
                  '"${prov.dailyQuote}"',
                  style: ahiraBody(
                    13,
                    color: const Color(0xFF92400E),
                  ).copyWith(fontStyle: FontStyle.italic, height: 1.7),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Period card ────────────────────────────────
            _PeriodCard(info: prov.periodInfo),
            const SizedBox(height: 12),

            // ── Water card ─────────────────────────────────
            _WaterCard(
              glasses: prov.waterGlasses,
              target: prov.waterTarget,
              onAdd: prov.addWater,
            ),
            const SizedBox(height: 12),

            // ── Medicine card ──────────────────────────────
            GlassCard(
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF8A6CFF), Color(0xFFA78BFA)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Center(
                      child: Text('💊', style: TextStyle(fontSize: 24)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Medications', style: ahiraHeading(15)),
                        Text(
                          'Track your daily medicines',
                          style: ahiraBody(12, color: AhiraColors.t3),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AhiraColors.t4),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Summary card ───────────────────────────────────────────────
class _SummaryCard extends StatelessWidget {
  final String greeting, date;
  final int overdue, today, upcoming;

  const _SummaryCard({
    required this.greeting,
    required this.date,
    required this.overdue,
    required this.today,
    required this.upcoming,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6C3FCE), Color(0xFF8B5CF6), Color(0xFFF472B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(greeting, style: ahiraHeading(20, color: Colors.white)),
          const SizedBox(height: 4),
          Text(
            date,
            style: ahiraBody(12, color: Colors.white.withValues(alpha: 0.75)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatusBox(emoji: '🔴', count: overdue, label: 'Overdue'),
              const SizedBox(width: 10),
              _StatusBox(emoji: '🟡', count: today, label: 'Today'),
              const SizedBox(width: 10),
              _StatusBox(emoji: '⚪', count: upcoming, label: 'Upcoming'),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBox extends StatelessWidget {
  final String emoji, label;
  final int count;
  const _StatusBox({
    required this.emoji,
    required this.count,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 2),
            Text('$count', style: ahiraHeading(22, color: Colors.white)),
            Text(
              label,
              style: ahiraBody(10, color: Colors.white.withValues(alpha: 0.72)),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Period card ────────────────────────────────────────────────
class _PeriodCard extends StatelessWidget {
  final Map<String, dynamic> info;
  const _PeriodCard({required this.info});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFF87171), Color(0xFFFB923C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    info['set'] == true ? '${info['remaining']}' : '--',
                    style: ahiraHeading(18, color: Colors.white),
                  ),
                  Text(
                    'days',
                    style: ahiraBody(
                      9,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info['set'] == true
                      ? 'Period in ${info['remaining']} days'
                      : 'Period in -- days',
                  style: ahiraHeading(14),
                ),
                if (info['set'] == true)
                  Text(
                    '${info['emoji']} ${info['phase']}',
                    style: ahiraBody(12, color: AhiraColors.t3),
                  ),
              ],
            ),
          ),
          Text('Track ›', style: ahiraBody(13, color: AhiraColors.t3)),
        ],
      ),
    );
  }
}

// ── Water card ────────────────────────────────────────────────
class _WaterCard extends StatelessWidget {
  final int glasses, target;
  final VoidCallback onAdd;
  const _WaterCard({
    required this.glasses,
    required this.target,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Water Intake 💧', style: ahiraHeading(15)),
              const Spacer(),
              Text(
                'Details ›',
                style: ahiraBody(12, color: AhiraColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: List.generate(
              target,
              (i) => Text(
                i < glasses ? '💧' : '🩶',
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              GestureDetector(
                onTap: onAdd,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: ahiraGradient,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AhiraColors.primary.withValues(alpha: 0.35),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$glasses / $target glasses',
                style: ahiraHeading(16, color: AhiraColors.primary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
