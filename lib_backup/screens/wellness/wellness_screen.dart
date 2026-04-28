import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';
import '../../core/theme.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common_widgets.dart';
import '../../core/constants.dart';

class WellnessScreen extends StatefulWidget {
  const WellnessScreen({super.key});
  @override
  State<WellnessScreen> createState() => _WellnessScreenState();
}

class _WellnessScreenState extends State<WellnessScreen> {
  String? _selectedMood;
  String? _moodResponse;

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

  static const Map<String, String> _moodResponses = {
    'happy':
        "You're glowing today! 🌟\n\nKeep doing whatever made you feel this way. That energy is contagious.",
    'calm':
        "What a peaceful state 🌿\n\nCalmness is a superpower. Use this energy to focus, create, or just breathe.",
    'tired':
        "You deserve rest — no guilt 💤\n\nDrink some water, take a short nap, and don't push yourself today.",
    'sad':
        "It's okay to feel sad 💜\n\nYou don't have to be okay all the time. Ahira is here. One moment at a time.",
    'stressed':
        "Take a breath — you've handled hard things before 💪\n\nBreak whatever is stressing you into tiny steps.",
    'anxious':
        "Your feelings are valid 💜\n\nTry grounding: name 5 things you see, 4 you touch, 3 you hear.",
    'energetic':
        "Love this energy! ⚡\n\nChannel it today. This is the perfect time to tackle what you've been putting off.",
    'grateful':
        "Gratitude is so powerful 🥰\n\nYou're in a beautiful headspace. Appreciate the small things today.",
  };

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    final period = prov.periodInfo;
    final rng = Random();
    final waterTip =
        AppConstants.waterTips[rng.nextInt(AppConstants.waterTips.length)];
    final periodTip =
        AppConstants.periodTips[rng.nextInt(AppConstants.periodTips.length)];

    return Container(
      decoration: BoxDecoration(gradient: ahiraSoftGradient),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text('Wellness', style: ahiraHeading(20)),
            Text(
              'Your daily health overview',
              style: ahiraBody(13, color: AhiraColors.t3),
            ),
            const SizedBox(height: 16),

            // ── Mood checker ───────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('How are you feeling? 💜', style: ahiraHeading(15)),
                  Text(
                    'Tap your mood — Ahira responds',
                    style: ahiraBody(12, color: AhiraColors.t3),
                  ),
                  const SizedBox(height: 14),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.85,
                    children: _moods.map((m) {
                      final isSelected = _selectedMood == m['key'];
                      return GestureDetector(
                        onTap: () => setState(() {
                          _selectedMood = m['key'];
                          _moodResponse = _moodResponses[m['key']];
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            vertical: 8,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AhiraColors.primary.withValues(alpha: 0.1)
                                : Colors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AhiraColors.primary
                                  : Colors.white.withValues(alpha: 0.9),
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                m['emoji']!,
                                style: const TextStyle(fontSize: 26),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m['label']!,
                                style: ahiraBody(
                                  10,
                                  color: isSelected
                                      ? AhiraColors.primary
                                      : AhiraColors.t3,
                                ).copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  if (_moodResponse != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AhiraColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AhiraColors.primary3.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _moodResponse!,
                        style: ahiraBody(13).copyWith(height: 1.65),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),

            // ── Period card ────────────────────────────────
            GlassCard(
              onTap: () => _showPeriodSheet(context, prov),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFB6C1), Color(0xFFFF9A76)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text('🌸', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Period Tracker', style: ahiraHeading(14)),
                        Text(
                          period['set'] == true
                              ? 'Next in ${period['remaining']} days · ${period['emoji']} ${period['phase']}'
                              : 'Tap to set your last period date',
                          style: ahiraBody(12, color: AhiraColors.t3),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AhiraColors.t4),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Water card ─────────────────────────────────
            GlassCard(
              onTap: () => _showWaterSheet(context, prov),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF93C5FD), Color(0xFF3B82F6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Center(
                      child: Text('💧', style: TextStyle(fontSize: 22)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Water Intake', style: ahiraHeading(14)),
                        Text(
                          '${prov.waterGlasses} / ${prov.waterTarget} glasses today',
                          style: ahiraBody(12, color: AhiraColors.t3),
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: prov.waterGlasses / prov.waterTarget,
                            backgroundColor: AhiraColors.primary3.withValues(
                              alpha: 0.2,
                            ),
                            valueColor: const AlwaysStoppedAnimation(
                              AhiraColors.primary,
                            ),
                            minHeight: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right, color: AhiraColors.t4),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Hydration tip ──────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("💡 Today's Hydration Tip", style: ahiraHeading(13)),
                  const SizedBox(height: 6),
                  Text(
                    waterTip,
                    style: ahiraBody(
                      13,
                      color: AhiraColors.t2,
                    ).copyWith(height: 1.6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ── Period tip ─────────────────────────────────
            GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('🌸 Period Health Tip', style: ahiraHeading(13)),
                  const SizedBox(height: 6),
                  Text(
                    periodTip,
                    style: ahiraBody(
                      13,
                      color: AhiraColors.t2,
                    ).copyWith(height: 1.6),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPeriodSheet(BuildContext context, AppProvider prov) {
    final period = prov.periodInfo;
    String dateVal = period['set'] == true ? (prov.lastPeriodDate ?? '') : '';
    int cycle = prov.cycleLength;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx2, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx2).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(28),
                topRight: Radius.circular(28),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('🌸 Period Settings', style: ahiraHeading(18)),
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () async {
                    final d = await showDatePicker(
                      context: ctx2,
                      initialDate: DateTime.now(),
                      firstDate: DateTime.now().subtract(
                        const Duration(days: 90),
                      ),
                      lastDate: DateTime.now(),
                    );
                    if (d != null) {
                      setModal(
                        () => dateVal =
                            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
                      );
                    }
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AhiraColors.primary3.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: AhiraColors.t3,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          dateVal.isEmpty
                              ? 'Tap to set last period date'
                              : dateVal,
                          style: ahiraBody(
                            14,
                            color: dateVal.isEmpty
                                ? AhiraColors.t4
                                : AhiraColors.t1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Cycle Length: $cycle days', style: ahiraHeading(14)),
                Slider(
                  value: cycle.toDouble(),
                  min: 21,
                  max: 45,
                  divisions: 24,
                  activeColor: AhiraColors.primary,
                  onChanged: (v) => setModal(() => cycle = v.round()),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: 'Save Settings',
                  onTap: () async {
                    if (dateVal.isNotEmpty) {
                      await prov.savePeriodDate(dateVal, cycle: cycle);
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showWaterSheet(BuildContext context, AppProvider prov) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28),
            topRight: Radius.circular(28),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('💧 Water Intake', style: ahiraHeading(18)),
            const SizedBox(height: 16),
            Text(
              '${prov.waterGlasses} / ${prov.waterTarget} glasses',
              style: ahiraHeading(32, color: AhiraColors.primary),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: List.generate(
                prov.waterTarget,
                (i) => Text(
                  i < prov.waterGlasses ? '💧' : '🩶',
                  style: const TextStyle(fontSize: 28),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: GradientButton(
                    label: '+ Add Glass',
                    onTap: () {
                      prov.addWater();
                      Navigator.pop(context);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      prov.removeWater();
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      side: const BorderSide(color: AhiraColors.primary),
                    ),
                    child: Text(
                      '− Remove',
                      style: ahiraBody(14, color: AhiraColors.primary),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () {
                prov.resetWater();
                Navigator.pop(context);
              },
              child: Text(
                '↺ Reset Today',
                style: ahiraBody(13, color: AhiraColors.t3),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
