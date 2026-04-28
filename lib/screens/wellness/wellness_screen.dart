import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_provider.dart';
import '../details/detail_screens.dart';

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});

  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  String? _selectedMood;

  static const List<Map<String, String>> _moods = [
    {'emoji': '😊', 'label': 'Happy', 'key': 'happy'},
    {'emoji': '😌', 'label': 'Calm', 'key': 'calm'},
    {'emoji': '😴', 'label': 'Tired', 'key': 'tired'},
    {'emoji': '😢', 'label': 'Sad', 'key': 'sad'},
    {'emoji': '😤', 'label': 'Stressed', 'key': 'stressed'},
    {'emoji': '😰', 'label': 'Anxious', 'key': 'anxious'},
    {'emoji': '⚡', 'label': 'Energetic', 'key': 'energetic'},
    {'emoji': '🥰', 'label': 'Grateful', 'key': 'grateful'},
  ];

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        const _WellnessHeader(),
        const SizedBox(height: 18),
        RepaintBoundary(
          child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF7E9FF).withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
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
              Text('How are you feeling? 💖', style: ahiraHeading(17)),
              const SizedBox(height: 6),
              Text(
                'Tap your mood — Ahira responds',
                style: ahiraBody(13, color: AhiraColors.t3),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _moods.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.9,
                ),
                itemBuilder: (context, index) {
                  final mood = _moods[index];
                  final selected = _selectedMood == mood['key'];
                  return RepaintBoundary(
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedMood = mood['key']),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected
                                ? AhiraColors.primary
                                : Colors.white.withValues(alpha: 0.8),
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              mood['emoji']!,
                              style: const TextStyle(fontSize: 28),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              mood['label']!,
                              style: ahiraBody(12, color: AhiraColors.t2)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          ),
        ),
        const SizedBox(height: 16),
        const _WellnessPeriodCard(),
        const SizedBox(height: 12),
        const _WellnessMedicationCard(),
        const SizedBox(height: 12),
        const _WellnessWaterCard(),
        const SizedBox(height: 12),
        const _WellnessGroceryCard(),
      ],
    );
  }
}

class _WellnessHeader extends StatelessWidget {
  const _WellnessHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Wellness', style: ahiraHeading(22)),
        const SizedBox(height: 4),
        Text(
          'Your daily health overview',
          style: ahiraBody(13, color: AhiraColors.t3),
        ),
      ],
    );
  }
}

class _WellnessPeriodCard extends StatelessWidget {
  const _WellnessPeriodCard();

  @override
  Widget build(BuildContext context) {
    final period = context.select<
        AppProvider,
        ({
          bool isSet,
          int remaining,
          String emoji,
          String phase,
        })>((p) {
      final info = p.periodInfo;
      return (
        isSet: info['set'] == true,
        remaining: (info['remaining'] as int?) ?? 0,
        emoji: (info['emoji'] as String?) ?? '',
        phase: (info['phase'] as String?) ?? '',
      );
    });

    return _WellnessCard(
      icon: '🌸',
      title: 'Period Tracker',
      subtitle: period.isSet
          ? 'Next in ${period.remaining} days • ${period.emoji} ${period.phase}'
          : 'Tap to set your last period date',
      accent: const [Color(0xFFFFC5D8), Color(0xFFFFB58C)],
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PeriodDetailScreen()),
      ),
    );
  }
}

class _WellnessMedicationCard extends StatelessWidget {
  const _WellnessMedicationCard();

  @override
  Widget build(BuildContext context) {
    final medication = context.select<AppProvider, ({int count, int lowStock})>(
      (p) => (
        count: p.medications.length,
        lowStock: p.medicationLowStockCount + p.medicationOutOfStockCount,
      ),
    );

    return _WellnessCard(
      icon: '💊',
      title: 'Medication Tracker',
      subtitle: medication.count == 0
          ? 'No medicines tracked'
          : '${medication.count} tracked • ${medication.lowStock} low stock',
      accent: const [Color(0xFFC5CBFF), Color(0xFFA8B4FF)],
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MedicationDetailScreen()),
      ),
    );
  }
}

class _WellnessWaterCard extends StatelessWidget {
  const _WellnessWaterCard();

  @override
  Widget build(BuildContext context) {
    final water = context.select<AppProvider, ({int glasses, int target, String liters})>(
      (p) => (
        glasses: p.waterGlasses,
        target: p.waterTarget,
        liters: p.waterConsumedLiters.toStringAsFixed(2),
      ),
    );

    return _WellnessCard(
      icon: '💧',
      title: 'Water Intake',
      subtitle:
          '${water.glasses} / ${water.target} glasses today • ${water.liters} L',
      accent: const [Color(0xFFB6E1FF), Color(0xFF88C7FF)],
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WaterDetailScreen()),
      ),
    );
  }
}

class _WellnessGroceryCard extends StatelessWidget {
  const _WellnessGroceryCard();

  @override
  Widget build(BuildContext context) {
    final grocery = context.select<AppProvider, ({int count, int urgent})>(
      (p) => (
        count: p.groceries.length,
        urgent: p.groceryUrgentCount,
      ),
    );

    return _WellnessCard(
      icon: '🛒',
      title: 'Grocery Tracker',
      subtitle: grocery.count == 0
          ? 'No grocery items tracked'
          : '${grocery.count} items • ${grocery.urgent} urgent',
      accent: const [Color(0xFFC8F3DD), Color(0xFFA6E5C5)],
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const GroceryDetailScreen()),
      ),
    );
  }
}

class _WellnessCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final List<Color> accent;
  final VoidCallback onTap;

  const _WellnessCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: AhiraColors.primary.withValues(alpha: 0.08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: accent),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(icon, style: const TextStyle(fontSize: 28)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ahiraHeading(16)),
                    const SizedBox(height: 6),
                    Text(subtitle, style: ahiraBody(13, color: AhiraColors.t3)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AhiraColors.t4),
            ],
          ),
        ),
      ),
    );
  }
}
