import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_provider.dart';
import '../details/detail_screens.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static final DateFormat _headerDateFormat = DateFormat('EEEE, d MMMM yyyy');

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();

    return RefreshIndicator(
      onRefresh: provider.loadReminders,
      color: AhiraColors.primary,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: const [
          _HomeSummarySection(),
          _HomeQuoteSection(),
          SizedBox(height: 14),
          _HomePeriodCard(),
          SizedBox(height: 14),
          _HomeWaterSection(),
          SizedBox(height: 14),
          _HomeMedicineSection(),
          SizedBox(height: 14),
          _HomeGrocerySection(),
          SizedBox(height: 12),
          _HomeAlertSection(),
        ],
      ),
    );
  }
}

class _HomeSummarySection extends StatelessWidget {
  const _HomeSummarySection();

  @override
  Widget build(BuildContext context) {
    final summary = context.select<AppProvider, ({String userName, int overdue, int today, int upcoming})>(
      (p) => (
        userName: p.user?.name ?? '',
        overdue: p.overdueCount,
        today: p.todayCount,
        upcoming: p.upcomingCount,
      ),
    );
    final firstName = summary.userName.trim().isEmpty
        ? 'Himu'
        : summary.userName.split(' ').first;
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';

    return RepaintBoundary(
      child: _SummaryCard(
        greeting: '$greeting, $firstName',
        dateText: HomeScreen._headerDateFormat.format(now),
        overdue: summary.overdue,
        today: summary.today,
        upcoming: summary.upcoming,
      ),
    );
  }
}

class _HomeQuoteSection extends StatelessWidget {
  const _HomeQuoteSection();

  @override
  Widget build(BuildContext context) {
    final quote = context.select<AppProvider, ({bool enabled, String text})>(
      (p) => (enabled: p.dailyQuotesEnabled, text: p.sessionQuote),
    );
    if (!quote.enabled) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: Column(
        children: [
          const SizedBox(height: 14),
          _QuoteCard(text: quote.text),
        ],
      ),
    );
  }
}

class _HomePeriodCard extends StatelessWidget {
  const _HomePeriodCard();

  @override
  Widget build(BuildContext context) {
    final period = context.select<
        AppProvider,
        ({
          bool isSet,
          int remaining,
          String emoji,
          String phase,
          double progress,
        })>((p) {
      final info = p.periodInfo;
      return (
        isSet: info['set'] == true,
        remaining: (info['remaining'] as int?) ?? 0,
        emoji: (info['emoji'] as String?) ?? '',
        phase: (info['phase'] as String?) ?? '',
        progress: ((info['progress'] as double?) ?? 0.0).clamp(0.0, 1.0),
      );
    });

    return RepaintBoundary(
      child: _HomePrimaryCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PeriodDetailScreen()),
      ),
      iconGradient: const [Color(0xFFFF756C), Color(0xFFFFB14C)],
      iconChild: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            period.isSet ? '${period.remaining}' : '--',
            style: ahiraHeading(17, color: Colors.white),
          ),
          Text(
            'days',
            style: ahiraBody(
              10,
              color: Colors.white.withValues(alpha: 0.84),
            ),
          ),
        ],
      ),
      title: period.isSet ? 'Period in ${period.remaining} days' : 'Period Tracker',
      subtitle: period.isSet
          ? '${period.emoji} ${period.phase}'
          : 'Track your cycle details',
      trailingText: 'Track',
      content: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: List.generate(8, (index) {
            final dotThreshold = (index + 1) / 8;
            final isFilled = period.progress >= dotThreshold;
            final isCurrent = !isFilled &&
                period.progress > index / 8 &&
                period.progress <= dotThreshold;
            return Container(
              width: 12,
              height: 12,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFilled
                    ? const Color(0xFF7241E6)
                    : isCurrent
                        ? const Color(0xFFF9C22E)
                        : const Color(0xFFE0D7F8),
              ),
            );
          }),
        ),
      ),
      ),
    );
  }
}

class _HomeWaterSection extends StatelessWidget {
  const _HomeWaterSection();

  @override
  Widget build(BuildContext context) {
    final water = context.select<AppProvider, ({int target, int glasses})>(
      (p) => (target: p.waterTarget, glasses: p.waterGlasses),
    );
    final provider = context.read<AppProvider>();
    return RepaintBoundary(
      child: _WaterCard(
        waterTarget: water.target,
        waterGlasses: water.glasses,
        onAddWater: provider.addWater,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const WaterDetailScreen()),
        ),
      ),
    );
  }
}

class _HomeMedicineSection extends StatelessWidget {
  const _HomeMedicineSection();

  @override
  Widget build(BuildContext context) {
    final medicine = context.select<AppProvider, ({int total, int lowStock, int taken})>(
      (p) => (
        total: p.medications.length,
        lowStock: p.medicationLowStockCount,
        taken: p.medicationTakenTodayCount,
      ),
    );

    return RepaintBoundary(
      child: _HomePrimaryCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MedicationDetailScreen()),
      ),
      iconGradient: const [Color(0xFF8A6CFF), Color(0xFFA78BFA)],
      iconChild: const Icon(
        Icons.medication_rounded,
        color: Colors.white,
        size: 34,
      ),
      title: 'Medicine Tracker',
      subtitle: 'Inventory and daily adherence snapshot',
      trailingText: 'Open',
      content: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            _MetricPill(
              label: 'Total',
              value: '${medicine.total}',
              bg: const Color(0xFFF0E9FF),
              fg: const Color(0xFF5C36B2),
            ),
            const SizedBox(width: 8),
            _MetricPill(
              label: 'Low Stock',
              value: '${medicine.lowStock}',
              bg: const Color(0xFFFFF3E8),
              fg: const Color(0xFFCE6A16),
            ),
            const SizedBox(width: 8),
            _MetricPill(
              label: 'Taken',
              value: '${medicine.taken}',
              bg: const Color(0xFFE9F8EE),
              fg: const Color(0xFF1F8A50),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _HomeGrocerySection extends StatelessWidget {
  const _HomeGrocerySection();

  @override
  Widget build(BuildContext context) {
    final grocery = context.select<AppProvider, ({int total, int urgent, int collected})>(
      (p) => (
        total: p.groceries.length,
        urgent: p.groceryUrgentCount,
        collected: p.groceryCollectedCount,
      ),
    );

    return RepaintBoundary(
      child: _HomePrimaryCard(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const GroceryDetailScreen()),
      ),
      iconGradient: const [Color(0xFF16A34A), Color(0xFF4ADE80)],
      iconChild: const Icon(
        Icons.shopping_cart_rounded,
        color: Colors.white,
        size: 34,
      ),
      title: 'Grocery Tracker',
      subtitle: 'Shopping progress and urgency status',
      trailingText: 'Open',
      content: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            _MetricPill(
              label: 'Total',
              value: '${grocery.total}',
              bg: const Color(0xFFE7F6ED),
              fg: const Color(0xFF1F8A50),
            ),
            const SizedBox(width: 8),
            _MetricPill(
              label: 'Urgent',
              value: '${grocery.urgent}',
              bg: const Color(0xFFFFF1EC),
              fg: const Color(0xFFC7583F),
            ),
            const SizedBox(width: 8),
            _MetricPill(
              label: 'Collected',
              value: '${grocery.collected}',
              bg: const Color(0xFFEAF3FF),
              fg: const Color(0xFF356AA3),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _HomeAlertSection extends StatelessWidget {
  const _HomeAlertSection();

  @override
  Widget build(BuildContext context) {
    final overdueCount = context.select<AppProvider, int>((p) => p.overdueCount);
    if (overdueCount <= 0) {
      return const SizedBox.shrink();
    }
    return RepaintBoundary(
      child: _AlertCard(
        color: const Color(0xFFFFE7E6),
        borderColor: const Color(0xFFF8B1AC),
        title: '$overdueCount overdue reminder${overdueCount == 1 ? '' : 's'}',
        subtitle: 'Open Planner to catch up on urgent tasks.',
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String greeting;
  final String dateText;
  final int overdue;
  final int today;
  final int upcoming;

  const _SummaryCard({
    required this.greeting,
    required this.dateText,
    required this.overdue,
    required this.today,
    required this.upcoming,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF6C3FCE), Color(0xFF8B5CF6), Color(0xFFF472B6)],
        ),
        borderRadius: BorderRadius.circular(34),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.24),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -36,
            top: -42,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -70,
            bottom: -70,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(greeting, style: ahiraHeading(24, color: Colors.white)),
              const SizedBox(height: 8),
              Text(
                dateText,
                style: ahiraBody(
                  14,
                  color: Colors.white.withValues(alpha: 0.76),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  _StatusMiniCard(
                    dotColor: const Color(0xFFFF5252),
                    label: 'Overdue',
                    value: overdue,
                  ),
                  const SizedBox(width: 12),
                  _StatusMiniCard(
                    dotColor: const Color(0xFFF9C22E),
                    label: 'Today',
                    value: today,
                  ),
                  const SizedBox(width: 12),
                  _StatusMiniCard(
                    dotColor: Colors.white.withValues(alpha: 0.92),
                    label: 'Upcoming',
                    value: upcoming,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusMiniCard extends StatelessWidget {
  final Color dotColor;
  final String label;
  final int value;

  const _StatusMiniCard({
    required this.dotColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(height: 10),
            Text('$value', style: ahiraHeading(26, color: Colors.white)),
            const SizedBox(height: 5),
            Text(
              label,
              style: ahiraBody(
                12,
                color: Colors.white.withValues(alpha: 0.82),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuoteCard extends StatelessWidget {
  final String text;

  const _QuoteCard({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5EE),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF5D9C9)),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Text(
        '"$text"',
        textAlign: TextAlign.center,
        style: ahiraBody(15, color: const Color(0xFF8E4A18)).copyWith(
          fontStyle: FontStyle.italic,
          height: 1.65,
        ),
      ),
    );
  }
}

class _HomePrimaryCard extends StatelessWidget {
  final VoidCallback onTap;
  final List<Color> iconGradient;
  final Widget iconChild;
  final String title;
  final String subtitle;
  final String trailingText;
  final Widget? content;

  const _HomePrimaryCard({
    required this.onTap,
    required this.iconGradient,
    required this.iconChild,
    required this.title,
    required this.subtitle,
    required this.trailingText,
    this.content,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: AhiraColors.primary.withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: iconGradient),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(child: iconChild),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: ahiraHeading(18)),
                      const SizedBox(height: 6),
                      Text(
                        subtitle,
                        style: ahiraBody(13, color: AhiraColors.t3),
                      ),
                    ],
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 64),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(trailingText, style: ahiraHeading(15)),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right_rounded, color: AhiraColors.t2),
              ],
            ),
            if (content != null) content!,
          ],
        ),
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  final int waterTarget;
  final int waterGlasses;
  final VoidCallback onAddWater;
  final VoidCallback onTap;

  const _WaterCard({
    required this.waterTarget,
    required this.waterGlasses,
    required this.onAddWater,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.08),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Water Intake', style: ahiraHeading(17)),
              const SizedBox(width: 6),
              const Text(
                '💧',
                style: TextStyle(fontSize: 18),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onTap,
                child: Text(
                  'Details',
                  style: ahiraHeading(14, color: AhiraColors.t1),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AhiraColors.t1),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 14,
            runSpacing: 12,
            children: List.generate(
              waterTarget,
              (index) => Icon(
                Icons.water_drop_rounded,
                color: index < waterGlasses
                    ? const Color(0xFF7FC6FF)
                    : const Color(0xFFE3E5EA),
                size: 32,
              ),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFF2EDFF),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: onAddWater,
                  child: Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      gradient: ahiraGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AhiraColors.primary.withValues(alpha: 0.2),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(Icons.add, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Text(
                    '$waterGlasses / $waterTarget glasses',
                    style: ahiraHeading(17, color: AhiraColors.primary),
                    maxLines: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  final Color color;
  final Color borderColor;
  final String title;
  final String subtitle;

  const _AlertCard({
    required this.color,
    required this.borderColor,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: ahiraHeading(14)),
          const SizedBox(height: 4),
          Text(subtitle, style: ahiraBody(12, color: AhiraColors.t3)),
        ],
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;
  final Color bg;
  final Color fg;

  const _MetricPill({
    required this.label,
    required this.value,
    required this.bg,
    required this.fg,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value,
              style: ahiraHeading(14, color: fg),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: ahiraBody(10, color: fg),
              textAlign: TextAlign.center,
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }
}
