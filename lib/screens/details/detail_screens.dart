import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/wellness_models.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common_widgets.dart';

class PeriodDetailScreen extends StatelessWidget {
  const PeriodDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final info = provider.periodInfo;
    final progress = (info['progress'] as double?) ?? 0.0;

    return _DetailScaffold(
      title: 'Period Tracker',
      subtitle: 'Cycle dashboard and health insights',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroPanel(
            title: info['set'] == true
                ? 'Next period in ${info['remaining']} days'
                : 'Set your previous period date to begin tracking',
            subtitle: info['set'] == true
                ? '${info['emoji']} ${info['phase']}'
                : 'Track your last period date and cycle length',
            accent: const [Color(0xFFFF8A7A), Color(0xFFFFB26B)],
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cycle Snapshot', style: ahiraHeading(18)),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                  backgroundColor: const Color(0xFFFFE3DB),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFFF8A7A)),
                ),
                const SizedBox(height: 14),
                _infoLine(
                  'Previous period start',
                  info['set'] == true ? '${provider.lastPeriodDate}' : '--',
                ),
                _infoLine(
                  'Cycle length',
                  '${provider.cycleLength} days',
                ),
                _infoLine(
                  'Current phase',
                  info['set'] == true
                      ? '${info['emoji']} ${info['phase']}'
                      : '--',
                ),
                _infoLine(
                  'Current day',
                  info['set'] == true ? 'Day ${info['dayInCycle']}' : '--',
                ),
                _infoLine(
                  'Expected date',
                  info['set'] == true ? '${info['nextDate']}' : '--',
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Set Previous Period Date',
            onTap: () => _showPeriodEditor(context, provider),
          ),
          const SizedBox(height: 18),
          Text('Health Tips', style: ahiraHeading(18)),
          const SizedBox(height: 10),
          ...provider.randomPeriodTips.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                radius: 18,
                child: Text(
                  '💡 $tip',
                  style: ahiraBody(13, color: AhiraColors.t2),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Cycle Insights', style: ahiraHeading(18)),
          const SizedBox(height: 10),
          ...provider.randomCycleInsights.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                radius: 18,
                child: Text(
                  '🌸 $tip',
                  style: ahiraBody(13, color: AhiraColors.t2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: ahiraBody(13, color: AhiraColors.t3)),
          ),
          Text(value, style: ahiraHeading(13)),
        ],
      ),
    );
  }

  void _showPeriodEditor(BuildContext context, AppProvider provider) {
    String dateValue = provider.lastPeriodDate ?? '';
    final cycleController =
        TextEditingController(text: provider.cycleLength.toString());

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      requestFocus: false,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 18),
                Text('Set Previous Period Date', style: ahiraHeading(20)),
                const SizedBox(height: 6),
                Text(
                  'Choose the first day of your last period and your cycle length.',
                  style: ahiraBody(13, color: AhiraColors.t3),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () async {
                    final picked = await _showSafeDatePicker(
                      sheetContext,
                      initialDate: DateTime.now(),
                      firstDate:
                          DateTime.now().subtract(const Duration(days: 180)),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setModal(
                        () =>
                            dateValue = DateFormat('yyyy-MM-dd').format(picked),
                      );
                    }
                  },
                  child: GlassCard(
                    radius: 18,
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_month_outlined),
                        const SizedBox(width: 12),
                        Text(
                          dateValue.isEmpty
                              ? 'Select last period start date'
                              : dateValue,
                          style: ahiraBody(14),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Cycle length (days)', style: ahiraHeading(15)),
                const SizedBox(height: 8),
                TextField(
                  controller: cycleController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    hintText: 'Enter cycle length (21-45)',
                    prefixIcon: Icon(Icons.edit_calendar_rounded),
                  ),
                ),
                GradientButton(
                  label: 'Save',
                  onTap: () async {
                    final cycle = int.tryParse(cycleController.text.trim());
                    if (dateValue.isNotEmpty && cycle != null) {
                      final safeCycle = cycle.clamp(21, 45);
                      await provider.savePeriodDate(
                        dateValue,
                        cycle: safeCycle,
                      );
                    }
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class WaterDetailScreen extends StatelessWidget {
  const WaterDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final progress = provider.waterTarget == 0
        ? 0.0
        : provider.waterGlasses / provider.waterTarget;

    return _DetailScaffold(
      title: 'Water Intake',
      subtitle: 'Glasses, liters, logs, and hydration tips',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroPanel(
            title:
                '${provider.waterGlasses} glasses • ${provider.waterConsumedLiters.toStringAsFixed(2)} L',
            subtitle:
                'Target ${provider.waterTarget} glasses • ${provider.waterTargetLiters.toStringAsFixed(2)} L',
            accent: const [Color(0xFF7A73FF), Color(0xFF4FB8FF)],
          ),
          const SizedBox(height: 16),
          GlassCard(
            child: Column(
              children: [
                SizedBox(
                  width: 150,
                  height: 150,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140,
                        height: 140,
                        child: CircularProgressIndicator(
                          value: progress.clamp(0.0, 1.0),
                          strokeWidth: 12,
                          backgroundColor: const Color(0xFFE5E9FF),
                          valueColor:
                              const AlwaysStoppedAnimation(Color(0xFF6C3FCE)),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${provider.waterGlasses}',
                            style: ahiraHeading(30),
                          ),
                          Text(
                            'glasses',
                            style: ahiraBody(12, color: AhiraColors.t3),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: List.generate(
                    provider.waterTarget,
                    (index) => Text(
                      index < provider.waterGlasses ? '💧' : '🫗',
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GradientButton(
                        label: '+ Add Water',
                        onTap: provider.addWater,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: provider.removeWater,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          side: const BorderSide(color: AhiraColors.primary),
                        ),
                        child: Text(
                          'Remove',
                          style: ahiraBody(14, color: AhiraColors.primary),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: provider.resetWater,
                  child: Text(
                    'Reset',
                    style: ahiraBody(13, color: AhiraColors.t3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Set Target',
            onTap: () => _showWaterTargetEditor(context, provider),
          ),
          const SizedBox(height: 18),
          Text('Today Log', style: ahiraHeading(18)),
          const SizedBox(height: 10),
          if (provider.waterLog.isEmpty)
            const EmptyState(
              emoji: '💧',
              title: 'No glasses logged yet',
              subtitle: 'Each glass you add will appear here with a timestamp.',
            )
          else
            ...provider.waterLog.take(8).map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GlassCard(
                      radius: 18,
                      child: Row(
                        children: [
                          Text(entry.time,
                              style: ahiraBody(12, color: AhiraColors.t4)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '💧 Glass ${entry.glass}',
                              style: ahiraHeading(13),
                            ),
                          ),
                          Text(
                            '+${entry.amountMl} ml',
                            style: ahiraBody(12, color: AhiraColors.t3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          const SizedBox(height: 12),
          Text('Weekly Chart', style: ahiraHeading(18)),
          const SizedBox(height: 10),
          GlassCard(
            child: SizedBox(
              height: 140,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: _buildWaterBars(provider),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text('Hydration Tips', style: ahiraHeading(18)),
          const SizedBox(height: 10),
          ...provider.randomWaterTips.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                radius: 18,
                child: Text('💧 $tip',
                    style: ahiraBody(13, color: AhiraColors.t2)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildWaterBars(AppProvider provider) {
    final days = List<DateTime>.generate(
      7,
      (index) => DateTime.now().subtract(Duration(days: 6 - index)),
    );
    final List<int> values = days
        .map((day) =>
            provider.waterWeekly[DateFormat('yyyy-MM-dd').format(day)] ?? 0)
        .toList();
    final maxValue =
        values.fold<int>(provider.waterTarget, (a, b) => a > b ? a : b);

    return days.map((day) {
      final key = DateFormat('yyyy-MM-dd').format(day);
      final value = provider.waterWeekly[key] ?? 0;
      final height = maxValue == 0 ? 8.0 : (value / maxValue) * 80 + 8;
      final isToday = DateUtils.isSameDay(day, DateTime.now());
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 26,
              height: height,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isToday
                      ? const [Color(0xFF6C3FCE), Color(0xFFF472B6)]
                      : const [Color(0xFFB3C5FF), Color(0xFF8DD8FF)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '$value',
                    style: ahiraBody(9, color: Colors.white)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat('EEE').format(day).substring(0, 3),
              style: ahiraBody(10, color: AhiraColors.t4),
            ),
          ],
        ),
      );
    }).toList();
  }

  void _showWaterTargetEditor(BuildContext context, AppProvider provider) {
    bool useLiters = false;
    final glassesController =
        TextEditingController(text: provider.waterTarget.toString());
    final litersController = TextEditingController(
      text: provider.waterTargetLiters.toStringAsFixed(2),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sheetHandle(),
                const SizedBox(height: 18),
                Text('Set Water Target', style: ahiraHeading(20)),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Glasses'),
                      selected: !useLiters,
                      onSelected: (_) => setModal(() => useLiters = false),
                    ),
                    ChoiceChip(
                      label: const Text('Liters'),
                      selected: useLiters,
                      onSelected: (_) => setModal(() => useLiters = true),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: useLiters ? litersController : glassesController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: useLiters ? '2.00' : '8',
                  ),
                ),
                const SizedBox(height: 16),
                GradientButton(
                  label: 'Save',
                  onTap: () async {
                    if (useLiters) {
                      final value =
                          double.tryParse(litersController.text.trim());
                      if (value != null) {
                        await provider.setWaterTargetLiters(value);
                      }
                    } else {
                      final value = int.tryParse(glassesController.text.trim());
                      if (value != null) {
                        await provider.setWaterTargetGlasses(value);
                      }
                    }
                    if (context.mounted) {
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MedicationDetailScreen extends StatefulWidget {
  const MedicationDetailScreen({super.key});

  @override
  State<MedicationDetailScreen> createState() => _MedicationDetailScreenState();
}

class _MedicationDetailScreenState extends State<MedicationDetailScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final filtered = provider.medicationsForFilter(_filter);
    final critical = filtered.where((item) => item.priority == 'high').toList();
    final daily = filtered.where((item) {
      final frequencies =
          item.frequencies.isEmpty ? [item.frequency] : item.frequencies;
      return item.priority != 'high' && !frequencies.contains('weekly');
    }).toList();
    final weekly = filtered.where((item) {
      final frequencies =
          item.frequencies.isEmpty ? [item.frequency] : item.frequencies;
      return frequencies.contains('weekly');
    }).toList();

    return _DetailScaffold(
      title: 'Medication Tracker',
      subtitle: 'Stock, reminders, and daily routine',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _summaryBox(
                value: '${provider.medications.length}',
                label: 'Total',
                color: AhiraColors.primary,
              ),
              const SizedBox(width: 10),
              _summaryBox(
                value:
                    '${provider.medicationLowStockCount + provider.medicationOutOfStockCount}',
                label: 'Low Stock',
                color: const Color(0xFFF87171),
              ),
              const SizedBox(width: 10),
              _summaryBox(
                value: '${provider.medicationTakenTodayCount}',
                label: 'Taken Today',
                color: const Color(0xFF4CAF50),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _filterRow(
            items: const [
              ('all', 'All'),
              ('morning', 'Morning'),
              ('afternoon', 'Afternoon'),
              ('evening', 'Evening'),
              ('weekly', 'Weekly'),
            ],
            selected: _filter,
            onChanged: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: 'Add Medicine',
            onTap: () => _showMedicationEditor(context),
          ),
          const SizedBox(height: 16),
          if (critical.isNotEmpty) ...[
            Text('Critical',
                style: ahiraHeading(17, color: const Color(0xFFF87171))),
            const SizedBox(height: 8),
            ...critical.map(
              (item) => _MedicationCard(
                item: item,
                onEdit: () => _showMedicationEditor(context, existing: item),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (daily.isNotEmpty) ...[
            Text('Daily', style: ahiraHeading(17)),
            const SizedBox(height: 8),
            ...daily.map(
              (item) => _MedicationCard(
                item: item,
                onEdit: () => _showMedicationEditor(context, existing: item),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (weekly.isNotEmpty) ...[
            Text('Weekly', style: ahiraHeading(17)),
            const SizedBox(height: 8),
            ...weekly.map(
              (item) => _MedicationCard(
                item: item,
                onEdit: () => _showMedicationEditor(context, existing: item),
              ),
            ),
          ],
          if (filtered.isEmpty)
            const EmptyState(
              emoji: '💊',
              title: 'No medicines added yet',
              subtitle: 'Add a medicine to build the full dashboard.',
            ),
        ],
      ),
    );
  }

  Widget _summaryBox({
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: GlassCard(
        radius: 18,
        child: Column(
          children: [
            Text(value, style: ahiraHeading(22, color: color)),
            const SizedBox(height: 4),
            Text(label, style: ahiraBody(11, color: AhiraColors.t3)),
          ],
        ),
      ),
    );
  }

  void _showMedicationEditor(BuildContext context,
      {MedicationEntry? existing}) {
    final frequencies = existing == null
        ? <String>['morning']
        : (existing.frequencies.isEmpty
            ? <String>[existing.frequency]
            : existing.frequencies);
    final nameController = TextEditingController(text: existing?.name ?? '');
    final doseController =
        TextEditingController(text: existing?.dose?.toString() ?? '');
    final stockController = TextEditingController(
      text: existing?.stock.toString() ?? '',
    );
    final notesController = TextEditingController(text: existing?.notes ?? '');
    final selectedFrequencies = <String>{...frequencies};
    String priority = existing?.priority ?? 'normal';
    bool combination = existing?.combination ?? false;
    bool submitting = false;
    TimeOfDay? pickedTime = _parseTimeOfDay(existing?.time);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      requestFocus: false,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sheetHandle(),
                  const SizedBox(height: 18),
                  Text(
                    existing == null ? 'Add Medicine' : 'Edit Medicine',
                    style: ahiraHeading(20),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    decoration:
                        const InputDecoration(hintText: 'Medicine name'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: doseController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: 'Dose'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: stockController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(hintText: 'Stock'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () async {
                      final time = await _showSafeTimePicker(
                        sheetContext,
                        initialTime: pickedTime ?? TimeOfDay.now(),
                      );
                      if (time != null && sheetContext.mounted) {
                        setModal(() => pickedTime = time);
                      }
                    },
                    child: GlassCard(
                      radius: 18,
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded),
                          const SizedBox(width: 12),
                          Text(
                            pickedTime == null
                                ? 'Pick time to take'
                                : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}',
                            style: ahiraBody(14),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('Frequency', style: ahiraHeading(14)),
                  const SizedBox(height: 4),
                  Text(
                    combination
                        ? 'Choose up to 2 frequencies'
                        : 'Choose exactly 1 frequency',
                    style: ahiraBody(12, color: AhiraColors.t3),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: const [
                      ('morning', 'Morning'),
                      ('afternoon', 'Afternoon'),
                      ('evening', 'Evening'),
                      ('weekly', 'Weekly'),
                    ]
                        .map(
                          (item) => ChoiceChip(
                            label: Text(item.$2),
                            selected: selectedFrequencies.contains(item.$1),
                            onSelected: (_) {
                              setModal(() {
                                if (!combination) {
                                  selectedFrequencies
                                    ..clear()
                                    ..add(item.$1);
                                  return;
                                }
                                if (selectedFrequencies.contains(item.$1)) {
                                  selectedFrequencies.remove(item.$1);
                                  if (selectedFrequencies.isEmpty) {
                                    selectedFrequencies.add(item.$1);
                                  }
                                  return;
                                }
                                if (selectedFrequencies.length >= 2) {
                                  return;
                                }
                                selectedFrequencies.add(item.$1);
                              });
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('Priority', style: ahiraHeading(14)),
                  const SizedBox(height: 8),
                  _filterRow(
                    items: const [
                      ('normal', 'Normal'),
                      ('high', 'High'),
                    ],
                    selected: priority,
                    onChanged: (value) => setModal(() => priority = value),
                  ),
                  const SizedBox(height: 12),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Combination medicine', style: ahiraBody(14)),
                    value: combination,
                    activeThumbColor: AhiraColors.primary,
                    onChanged: (value) => setModal(() {
                      combination = value;
                      if (!combination && selectedFrequencies.length > 1) {
                        final first = selectedFrequencies.first;
                        selectedFrequencies
                          ..clear()
                          ..add(first);
                      }
                    }),
                  ),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Notes'),
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    label:
                        existing == null ? 'Save Medicine' : 'Update Medicine',
                    loading: submitting,
                    onTap: () async {
                      if (submitting) {
                        return;
                      }
                      final name = nameController.text.trim();
                      final stock = int.tryParse(stockController.text.trim());
                      if (name.isEmpty || stock == null) {
                        return;
                      }
                      final frequencies = selectedFrequencies.toList();
                      final primaryFrequency =
                          frequencies.isEmpty ? 'morning' : frequencies.first;
                      setModal(() => submitting = true);
                      final provider = context.read<AppProvider>();
                      if (existing == null) {
                        await provider.addMedicationEntry(
                          name: name,
                          dose: int.tryParse(doseController.text.trim()),
                          stock: stock,
                          time: pickedTime == null
                              ? null
                              : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}',
                          frequency: primaryFrequency,
                          frequencies: frequencies,
                          combination: combination,
                          priority: priority,
                          notes: notesController.text,
                        );
                      } else {
                        await provider.updateMedicationEntry(
                          id: existing.id,
                          name: name,
                          dose: int.tryParse(doseController.text.trim()),
                          stock: stock,
                          time: pickedTime == null
                              ? null
                              : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}',
                          frequency: primaryFrequency,
                          frequencies: frequencies,
                          combination: combination,
                          priority: priority,
                          notes: notesController.text,
                        );
                      }
                      if (sheetContext.mounted) {
                        setModal(() => submitting = false);
                      }
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class GroceryDetailScreen extends StatefulWidget {
  const GroceryDetailScreen({super.key});

  @override
  State<GroceryDetailScreen> createState() => _GroceryDetailScreenState();
}

class _GroceryDetailScreenState extends State<GroceryDetailScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final filtered = provider.groceriesForCategory(_filter);
    final urgent = filtered
        .where((item) => item.urgency == 'urgent' && !item.checked)
        .toList();

    return _DetailScaffold(
      title: 'Grocery List',
      subtitle: 'Urgent items, categories, and collection tracking',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _summaryBox(
                value: '${provider.groceries.length}',
                label: 'Total Items',
                color: AhiraColors.primary,
              ),
              const SizedBox(width: 10),
              _summaryBox(
                value: '${provider.groceryUrgentCount}',
                label: 'Urgent',
                color: const Color(0xFFF87171),
              ),
              const SizedBox(width: 10),
              _summaryBox(
                value: '${provider.groceryCollectedCount}',
                label: 'Collected',
                color: const Color(0xFF4CAF50),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _filterRow(
            items: const [
              ('all', 'All'),
              ('veggies', 'Veggies'),
              ('dairy', 'Dairy'),
              ('snacks', 'Snacks'),
              ('other', 'Other'),
            ],
            selected: _filter,
            onChanged: (value) => setState(() => _filter = value),
          ),
          const SizedBox(height: 14),
          GradientButton(
            label: 'Add Grocery Item',
            onTap: () => _showGroceryEditor(context),
          ),
          const SizedBox(height: 16),
          if (urgent.isNotEmpty) ...[
            Text('Urgent Items',
                style: ahiraHeading(17, color: const Color(0xFFF87171))),
            const SizedBox(height: 8),
            ...urgent.map(
              (item) => _GroceryCard(
                item: item,
                onEdit: () => _showGroceryEditor(context, existing: item),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text('All Items', style: ahiraHeading(17)),
          const SizedBox(height: 8),
          if (filtered.isEmpty)
            const EmptyState(
              emoji: '🛒',
              title: 'No items yet',
              subtitle: 'Add groceries to fill this dashboard.',
            )
          else
            ...filtered.map(
              (item) => _GroceryCard(
                item: item,
                onEdit: () => _showGroceryEditor(context, existing: item),
              ),
            ),
        ],
      ),
    );
  }

  Widget _summaryBox({
    required String value,
    required String label,
    required Color color,
  }) {
    return Expanded(
      child: GlassCard(
        radius: 18,
        child: Column(
          children: [
            Text(value, style: ahiraHeading(22, color: color)),
            const SizedBox(height: 4),
            Text(label, style: ahiraBody(11, color: AhiraColors.t3)),
          ],
        ),
      ),
    );
  }

  void _showGroceryEditor(BuildContext context, {GroceryEntry? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final quantityController = TextEditingController(
      text: existing?.quantity.toString() ?? '1',
    );
    final notesController = TextEditingController(text: existing?.notes ?? '');
    String unit = existing?.unit ?? 'pcs';
    String category = existing?.category ?? 'veggies';
    String urgency = existing?.urgency ?? 'normal';
    String reminderCadence = existing?.reminderCadence ?? 'daily_once';
    final customIntervalController = TextEditingController(
      text: existing?.customIntervalHours?.toString() ?? '6',
    );
    DateTime? deadline = existing?.deadline == null || existing?.deadline == ''
        ? null
        : DateTime.tryParse(existing?.deadline ?? '');
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      requestFocus: false,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sheetHandle(),
                  const SizedBox(height: 18),
                  Text(
                    existing == null ? 'Add Grocery Item' : 'Edit Grocery Item',
                    style: ahiraHeading(20),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(hintText: 'Item name'),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: quantityController,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(hintText: 'Quantity'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: unit,
                          items: const [
                            'pcs',
                            'kg',
                            'grams',
                            'liters',
                            'pack',
                            'dozen',
                          ]
                              .map(
                                (value) => DropdownMenuItem(
                                  value: value,
                                  child: Text(value),
                                ),
                              )
                              .toList(),
                          onChanged: (value) => setModal(() => unit = value!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    items: const [
                      ('veggies', 'Veggies'),
                      ('dairy', 'Dairy'),
                      ('snacks', 'Snacks'),
                      ('other', 'Other'),
                    ]
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.$1,
                            child: Text(item.$2),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setModal(() => category = value!),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: urgency,
                    items: const [
                      ('normal', 'Normal'),
                      ('urgent', 'Urgent'),
                      ('low', 'Low'),
                    ]
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.$1,
                            child: Text(item.$2),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setModal(() => urgency = value!),
                  ),
                  const SizedBox(height: 12),
                  Text('Reminder cadence', style: ahiraHeading(14)),
                  const SizedBox(height: 8),
                  _filterRow(
                    items: const [
                      ('daily_once', 'Once Daily'),
                      ('daily_twice', 'Twice Daily'),
                      ('daily_three', '3x Daily'),
                      ('custom', 'Custom'),
                    ],
                    selected: reminderCadence,
                    onChanged: (value) =>
                        setModal(() => reminderCadence = value),
                  ),
                  if (reminderCadence == 'custom') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: customIntervalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Custom interval in hours (1-12)',
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () async {
                      final date = await _showSafeDatePicker(
                        sheetContext,
                        initialDate: deadline ?? DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date == null) {
                        return;
                      }
                      if (!sheetContext.mounted) {
                        return;
                      }
                      final time = await _showSafeTimePicker(
                        sheetContext,
                        initialTime: deadline == null
                            ? TimeOfDay.now()
                            : TimeOfDay.fromDateTime(deadline!),
                      );
                      if (time == null) {
                        setModal(() => deadline = date);
                      } else {
                        setModal(
                          () => deadline = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          ),
                        );
                      }
                    },
                    child: GlassCard(
                      radius: 18,
                      child: Row(
                        children: [
                          const Icon(Icons.event_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              deadline == null
                                  ? 'Optional deadline'
                                  : DateFormat('yyyy-MM-dd HH:mm')
                                      .format(deadline!),
                              style: ahiraBody(14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Notes'),
                  ),
                  const SizedBox(height: 16),
                  GradientButton(
                    label: existing == null ? 'Save Item' : 'Update Item',
                    loading: submitting,
                    onTap: () async {
                      if (submitting) {
                        return;
                      }
                      final name = nameController.text.trim();
                      final quantity =
                          int.tryParse(quantityController.text.trim()) ?? 1;
                      final customInterval = reminderCadence == 'custom'
                          ? int.tryParse(customIntervalController.text.trim())
                          : null;
                      if (name.isEmpty) {
                        return;
                      }
                      if (reminderCadence == 'custom' &&
                          (customInterval == null ||
                              customInterval < 1 ||
                              customInterval > 12)) {
                        return;
                      }
                      setModal(() => submitting = true);
                      final provider = context.read<AppProvider>();
                      if (existing == null) {
                        await provider.addGroceryEntry(
                          name: name,
                          quantity: quantity,
                          unit: unit,
                          category: category,
                          urgency: urgency,
                          deadline: deadline?.toIso8601String(),
                          reminderCadence: reminderCadence,
                          customIntervalHours: customInterval,
                          notes: notesController.text,
                        );
                      } else {
                        await provider.updateGroceryEntry(
                          id: existing.id,
                          name: name,
                          quantity: quantity,
                          unit: unit,
                          category: category,
                          urgency: urgency,
                          deadline: deadline?.toIso8601String(),
                          reminderCadence: reminderCadence,
                          customIntervalHours: customInterval,
                          notes: notesController.text,
                        );
                      }
                      if (sheetContext.mounted) {
                        setModal(() => submitting = false);
                      }
                      if (context.mounted) {
                        Navigator.pop(context);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WellnessDashboardScreen extends StatelessWidget {
  const WellnessDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final info = provider.periodInfo;

    return _DetailScaffold(
      title: 'Wellness Dashboard',
      subtitle: 'Water, cycle, medicine, and grocery in one place',
      child: Column(
        children: [
          _wellnessSummaryCard(
            icon: '💧',
            title: 'Water Summary',
            subtitle:
                '${provider.waterGlasses}/${provider.waterTarget} glasses • ${provider.waterConsumedLiters.toStringAsFixed(2)} L',
          ),
          const SizedBox(height: 10),
          _wellnessSummaryCard(
            icon: '🌸',
            title: 'Period Summary',
            subtitle: info['set'] == true
                ? 'Next in ${info['remaining']} days • ${info['phase']}'
                : 'Set your last period date',
          ),
          const SizedBox(height: 10),
          _wellnessSummaryCard(
            icon: '💊',
            title: 'Medicine Summary',
            subtitle:
                '${provider.medications.length} tracked • ${provider.medicationLowStockCount + provider.medicationOutOfStockCount} low stock',
          ),
          const SizedBox(height: 10),
          _wellnessSummaryCard(
            icon: '🛒',
            title: 'Grocery Summary',
            subtitle:
                '${provider.groceries.length} items • ${provider.groceryUrgentCount} urgent',
          ),
        ],
      ),
    );
  }

  Widget _wellnessSummaryCard({
    required String icon,
    required String title,
    required String subtitle,
  }) {
    return GlassCard(
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ahiraHeading(16)),
                const SizedBox(height: 4),
                Text(subtitle, style: ahiraBody(13, color: AhiraColors.t3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  final MedicationEntry item;
  final VoidCallback onEdit;

  const _MedicationCard({
    required this.item,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final progress =
        item.originalStock == 0 ? 0.0 : item.stock / item.originalStock;
    final frequencies =
        item.frequencies.isEmpty ? [item.frequency] : item.frequencies;
    final stockColor = item.stock == 0
        ? const Color(0xFFF87171)
        : item.stock <= 5
            ? const Color(0xFFFFB347)
            : AhiraColors.primary;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: item.priority == 'high'
                      ? const [Color(0xFFFF8A7A), Color(0xFFFFB26B)]
                      : const [Color(0xFFC5CBFF), Color(0xFFA8B4FF)],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(item.emoji, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name +
                        (item.priority == 'high' ? '  CRITICAL' : '') +
                        (item.combination ? ' • Combo' : ''),
                    style: ahiraHeading(
                      14,
                      color: item.priority == 'high'
                          ? const Color(0xFFF87171)
                          : AhiraColors.t1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (item.dose != null) '${item.dose} mg',
                      frequencies.join(' + '),
                      if (item.time != null) '⏰ ${item.time}',
                    ].join(' • '),
                    style: ahiraBody(12, color: AhiraColors.t3),
                  ),
                  if (item.notes.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      item.notes,
                      style: ahiraBody(11, color: AhiraColors.t4),
                    ),
                  ],
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress.clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: stockColor.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation(stockColor),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${item.stock} left',
                    style: ahiraBody(11, color: stockColor),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1E8FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AhiraColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => provider.toggleMedicationTaken(item.id),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: item.taken ? AhiraColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                          color: AhiraColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: item.taken ? Colors.white : AhiraColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => provider.deleteMedication(item.id),
                  child: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFDECEC),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: Color(0xFFF87171),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroceryCard extends StatelessWidget {
  final GroceryEntry item;
  final VoidCallback onEdit;

  const _GroceryCard({
    required this.item,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.read<AppProvider>();
    final isOverdue = item.deadline != null &&
        item.deadline!.isNotEmpty &&
        DateTime.tryParse(item.deadline!)?.isBefore(DateTime.now()) == true &&
        !item.checked;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: item.checked ? 0.5 : 1,
        child: GlassCard(
          child: Row(
            children: [
              GestureDetector(
                onTap: () => provider.toggleGroceryChecked(item.id),
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: item.checked ? AhiraColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: AhiraColors.primary.withValues(alpha: 0.3)),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: item.checked ? Colors.white : AhiraColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item.emoji} ${item.name}',
                      style: ahiraHeading(14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${item.quantity} ${item.unit}'
                      '${item.notes.isNotEmpty ? ' • ${item.notes}' : ''}',
                      style: ahiraBody(12, color: AhiraColors.t3),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (item.urgency == 'urgent')
                          _badge('Urgent', const Color(0xFFFDECEC),
                              const Color(0xFFF87171)),
                        if (item.urgency == 'low')
                          _badge(
                              'Low', const Color(0xFFF4F1FB), AhiraColors.t4),
                        if (item.deadline != null &&
                            item.deadline!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            isOverdue
                                ? '📅 overdue'
                                : '📅 ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(item.deadline!))}',
                            style: ahiraBody(
                              11,
                              color: isOverdue
                                  ? const Color(0xFFF87171)
                                  : AhiraColors.t4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  GestureDetector(
                    onTap: onEdit,
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1E8FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: AhiraColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => provider.deleteGrocery(item.id),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDECEC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: Color(0xFFF87171),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color background, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        text,
        style: ahiraBody(10, color: textColor)
            .copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _DetailScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _DetailScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: ahiraSoftGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chevron_left),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: ahiraHeading(22)),
                        Text(
                          subtitle,
                          style: ahiraBody(13, color: AhiraColors.t3),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Color> accent;

  const _HeroPanel({
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: accent,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: accent.first.withValues(alpha: 0.25),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: ahiraHeading(24, color: Colors.white)),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: ahiraBody(14, color: Colors.white.withValues(alpha: 0.86)),
          ),
        ],
      ),
    );
  }
}

Widget _filterRow({
  required List<(String, String)> items,
  required String selected,
  required ValueChanged<String> onChanged,
}) {
  return SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(item.$2),
                selected: selected == item.$1,
                onSelected: (_) => onChanged(item.$1),
              ),
            ),
          )
          .toList(),
    ),
  );
}

Widget _sheetHandle() {
  return Center(
    child: Container(
      width: 42,
      height: 4,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(99),
      ),
    ),
  );
}

TimeOfDay? _parseTimeOfDay(String? value) {
  if (value == null || value.isEmpty) {
    return null;
  }
  final parts = value.split(':');
  if (parts.length != 2) {
    return null;
  }
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) {
    return null;
  }
  return TimeOfDay(hour: hour, minute: minute);
}

void _dismissKeyboard(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
}

Future<DateTime?> _showSafeDatePicker(
  BuildContext context, {
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
}) async {
  _dismissKeyboard(context);
  final picked = await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  FocusManager.instance.primaryFocus?.unfocus();
  return picked;
}

Future<TimeOfDay?> _showSafeTimePicker(
  BuildContext context, {
  required TimeOfDay initialTime,
}) async {
  _dismissKeyboard(context);
  final picked = await showTimePicker(
    context: context,
    initialTime: initialTime,
  );
  FocusManager.instance.primaryFocus?.unfocus();
  return picked;
}
