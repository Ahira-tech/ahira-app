import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/reminder.dart';
import '../../providers/app_provider.dart';
import '../../widgets/common_widgets.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});

  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _selected = DateTime.now();
  String _category = 'selected';

  @override
  Widget build(BuildContext context) {
    final pendingTasks = context.select<AppProvider, List<Reminder>>(
      (provider) => provider.pendingTasks,
    );
    final missedTasks = context.select<AppProvider, List<Reminder>>(
      (provider) => provider.missedTasks,
    );
    final completedTasks = context.select<AppProvider, List<Reminder>>(
      (provider) => provider.completedTasks,
    );
    final addingReminder = context.select<AppProvider, bool>(
      (provider) => provider.savingReminder,
    );
    final selectedDay =
        DateTime(_selected.year, _selected.month, _selected.day);
    final selectedKey = DateFormat('yyyy-MM-dd').format(selectedDay);
    final activeTasks = [...pendingTasks]..sort(_compareReminders);
    final missedForCategory = [...missedTasks]..sort(_compareReminders);
    final completedForCategory = [...completedTasks]..sort(_compareReminders);

    final selectedItems =
        activeTasks.where((item) => item.date == selectedKey).toList();
    final upcomingItems = activeTasks.where((item) {
      final scheduled = _scheduledAt(item);
      if (scheduled == null) {
        return false;
      }
      final startOfNextDay =
          DateTime(selectedDay.year, selectedDay.month, selectedDay.day + 1);
      return !scheduled.isBefore(startOfNextDay);
    }).toList();
    final viewData = _currentView(
      selectedItems: selectedItems,
      upcomingItems:
          upcomingItems.where((item) => item.date != selectedKey).toList(),
      missedItems: missedForCategory,
      completedItems: completedForCategory,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('My Planner', style: ahiraHeading(22)),
                  const SizedBox(height: 4),
                  Text(
                    DateFormat('EEEE, d MMMM').format(_selected),
                    style: ahiraBody(13, color: AhiraColors.t3),
                  ),
                ],
              ),
            ),
            IgnorePointer(
              ignoring: addingReminder,
              child: AnimatedOpacity(
                opacity: addingReminder ? 0.65 : 1,
                duration: const Duration(milliseconds: 180),
                child: GestureDetector(
                  onTap: () => _showPlannerEditor(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: ahiraGradient,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: AhiraColors.primary.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: addingReminder
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            '+ Add',
                            style: ahiraHeading(15, color: Colors.white),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        GlassCard(
          radius: 28,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('Schedule', style: ahiraHeading(16)),
                  const Spacer(),
                  Text(
                    'Tap a day to focus',
                    style: ahiraBody(12, color: AhiraColors.t3),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 98,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 14,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final date = DateTime.now().add(Duration(days: index - 2));
                    final normalized =
                        DateTime(date.year, date.month, date.day);
                    final isSelected = DateUtils.isSameDay(date, _selected);
                    final isToday = DateUtils.isSameDay(date, DateTime.now());
                    final count = activeTasks.where((item) {
                      return item.date ==
                          DateFormat('yyyy-MM-dd').format(normalized);
                    }).length;

                    return GestureDetector(
                      onTap: () => setState(() => _selected = normalized),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 76,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          gradient: isSelected ? ahiraGradient : null,
                          color: isSelected
                              ? null
                              : Colors.white.withValues(alpha: 0.86),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: isToday && !isSelected
                                ? AhiraColors.primary.withValues(alpha: 0.28)
                                : Colors.white.withValues(alpha: 0.9),
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AhiraColors.primary
                                        .withValues(alpha: 0.2),
                                    blurRadius: 14,
                                    offset: const Offset(0, 6),
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              DateFormat('EEE').format(date),
                              style: ahiraBody(
                                12,
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.82)
                                    : AhiraColors.t3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${date.day}',
                              style: ahiraHeading(
                                22,
                                color:
                                    isSelected ? Colors.white : AhiraColors.t1,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? Colors.white.withValues(alpha: 0.18)
                                    : const Color(0xFFF1E8FF),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                count == 0 ? 'Free' : '$count',
                                style: ahiraBody(
                                  10,
                                  color: isSelected
                                      ? Colors.white
                                      : AhiraColors.primary,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _filterRow(
          items: [
            ('selected', 'Selected Day', selectedItems.length),
            (
              'upcoming',
              'Upcoming',
              upcomingItems.where((item) => item.date != selectedKey).length
            ),
            ('missed', 'Missed', missedForCategory.length),
            ('done', 'Done', completedForCategory.length),
          ],
          selected: _category,
          onChanged: (value) => setState(() => _category = value),
        ),
        const SizedBox(height: 18),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _PlannerSection(
            key: ValueKey<String>(_category),
            title: viewData.$1,
            items: viewData.$2,
            emptyText: viewData.$3,
            dimmed: viewData.$4,
            onEdit: (item) => _showPlannerEditor(context, existing: item),
          ),
        ),
      ],
    );
  }

  (String, List<Reminder>, String, bool) _currentView({
    required List<Reminder> selectedItems,
    required List<Reminder> upcomingItems,
    required List<Reminder> missedItems,
    required List<Reminder> completedItems,
  }) {
    switch (_category) {
      case 'upcoming':
        return (
          'UPCOMING',
          upcomingItems,
          'No upcoming items in this view',
          false,
        );
      case 'missed':
        return (
          'MISSED',
          missedItems,
          'Nothing has been missed',
          true,
        );
      case 'done':
        return (
          'DONE',
          completedItems,
          'Completed tasks will appear here',
          true,
        );
      case 'selected':
      default:
        return (
          'SELECTED DAY',
          selectedItems,
          'No planner items scheduled for this day',
          false,
        );
    }
  }

  void _showPlannerEditor(BuildContext context, {Reminder? existing}) {
    final parsed = _splitPlannerTask(existing?.task ?? '');
    final taskController = TextEditingController(text: parsed.$2);
    DateTime? pickedDate =
        existing?.date == null ? null : DateTime.tryParse(existing?.date ?? '');
    TimeOfDay? pickedTime = _parseTimeOfDay(existing?.time);
    String type = parsed.$1;
    String priority = existing?.priority ?? 'normal';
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
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sheetHandle(),
                  const SizedBox(height: 18),
                  Text(
                    existing == null ? 'Add Planner Item' : 'Edit Planner Item',
                    style: ahiraHeading(19),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Task name, date, time, type, and priority',
                    style: ahiraBody(13, color: AhiraColors.t3),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: taskController,
                    decoration: const InputDecoration(hintText: 'Task name'),
                  ),
                  const SizedBox(height: 14),
                  Text('Type', style: ahiraHeading(14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['reminder', 'task', 'event'].map((label) {
                      final selected = type == label;
                      return ChoiceChip(
                        label: Text(
                          '${label[0].toUpperCase()}${label.substring(1)}',
                          style: ahiraBody(
                            12,
                            color: selected ? Colors.white : AhiraColors.t2,
                          ),
                        ),
                        selected: selected,
                        selectedColor: AhiraColors.primary,
                        onSelected: (_) => setModal(() => type = label),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text('Priority', style: ahiraHeading(14)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['low', 'normal', 'high'].map((label) {
                      final selected = priority == label;
                      return ChoiceChip(
                        label: Text(
                          '${label[0].toUpperCase()}${label.substring(1)}',
                          style: ahiraBody(
                            12,
                            color: selected ? Colors.white : AhiraColors.t2,
                          ),
                        ),
                        selected: selected,
                        selectedColor: label == 'high'
                            ? AhiraColors.red
                            : AhiraColors.primary,
                        onSelected: (_) => setModal(() => priority = label),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await _showSafeDatePicker(
                              sheetContext,
                              initialDate: pickedDate ?? DateTime.now(),
                              firstDate: DateTime.now()
                                  .subtract(const Duration(days: 7)),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );
                            if (picked != null && sheetContext.mounted) {
                              setModal(() => pickedDate = picked);
                            }
                          },
                          child: Text(
                            pickedDate == null
                                ? 'Pick Date'
                                : DateFormat('d MMM').format(pickedDate!),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final picked = await _showSafeTimePicker(
                              sheetContext,
                              initialTime: pickedTime ?? TimeOfDay.now(),
                            );
                            if (picked != null && sheetContext.mounted) {
                              setModal(() => pickedTime = picked);
                            }
                          },
                          child: Text(
                            pickedTime == null
                                ? 'Pick Time'
                                : pickedTime!.format(sheetContext),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  GradientButton(
                    label: existing == null ? 'Save' : 'Update',
                    loading: submitting,
                    onTap: () async {
                      if (submitting) {
                        return;
                      }
                      final task = taskController.text.trim();
                      if (task.isEmpty) {
                        return;
                      }
                      final date = pickedDate == null
                          ? null
                          : DateFormat('yyyy-MM-dd').format(pickedDate!);
                      final time = pickedTime == null
                          ? null
                          : '${pickedTime!.hour.toString().padLeft(2, '0')}:${pickedTime!.minute.toString().padLeft(2, '0')}';
                      setModal(() => submitting = true);
                      final composedTask = _composePlannerTask(type, task);
                      final provider = context.read<AppProvider>();
                      final ok = existing == null
                          ? await provider.addReminder(
                              task: composedTask,
                              date: date,
                              time: time,
                              priority: priority,
                            )
                          : await provider.updateReminder(
                              id: existing.id,
                              task: composedTask,
                              date: date,
                              time: time,
                              priority: priority,
                            );
                      if (sheetContext.mounted) {
                        setModal(() => submitting = false);
                      }
                      if (ok && context.mounted) {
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

  DateTime? _scheduledAt(Reminder item) {
    if (item.date == null || item.date!.isEmpty) {
      return null;
    }
    final parsed = DateTime.tryParse(item.date!);
    if (parsed == null) {
      return null;
    }
    final time = _parseTimeOfDay(item.time);
    if (time == null) {
      return DateTime(parsed.year, parsed.month, parsed.day, 23, 59);
    }
    return DateTime(
      parsed.year,
      parsed.month,
      parsed.day,
      time.hour,
      time.minute,
    );
  }

  int _compareReminders(Reminder a, Reminder b) {
    final aScheduled = _scheduledAt(a);
    final bScheduled = _scheduledAt(b);
    if (aScheduled == null && bScheduled == null) {
      return a.id.compareTo(b.id);
    }
    if (aScheduled == null) {
      return 1;
    }
    if (bScheduled == null) {
      return -1;
    }
    final compare = aScheduled.compareTo(bScheduled);
    if (compare != 0) {
      return compare;
    }
    return a.id.compareTo(b.id);
  }
}

class _PlannerSection extends StatelessWidget {
  final String title;
  final List<Reminder> items;
  final String emptyText;
  final bool dimmed;
  final ValueChanged<Reminder> onEdit;

  const _PlannerSection({
    super.key,
    required this.title,
    required this.items,
    required this.emptyText,
    required this.onEdit,
    this.dimmed = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              title,
              style: ahiraBody(15, color: AhiraColors.t4).copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Divider(color: Colors.white.withValues(alpha: 0.95)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Text(emptyText, style: ahiraBody(13, color: AhiraColors.t3)),
          )
        else
          ...items.map(
            (item) => _PlannerTaskCard(
              item: item,
              dimmed: dimmed,
              onEdit: () => onEdit(item),
            ),
          ),
      ],
    );
  }
}

class _PlannerTaskCard extends StatelessWidget {
  final Reminder item;
  final bool dimmed;
  final VoidCallback onEdit;

  const _PlannerTaskCard({
    required this.item,
    required this.dimmed,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AppProvider, bool>(
      (provider) => provider.isReminderActionBusy(item.id),
    );
    final parsed = _splitPlannerTask(item.task);
    final subtitleParts = <String>[
      parsed.$1.toUpperCase(),
      if (item.date != null && item.date!.isNotEmpty) item.date!,
      if (item.time != null && item.time!.isNotEmpty) item.time!,
    ];

    return Opacity(
      opacity: dimmed ? 0.68 : 1,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GlassCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 10,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: item.priority == 'high'
                        ? const [Color(0xFFF87171), Color(0xFFFFB26B)]
                        : item.priority == 'low'
                            ? const [Color(0xFFC9C3D9), Color(0xFFE8E3F3)]
                            : const [Color(0xFF6C3FCE), Color(0xFFF472B6)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(parsed.$2, style: ahiraHeading(14)),
                    const SizedBox(height: 4),
                    Text(
                      subtitleParts.join(' • '),
                      style: ahiraBody(12, color: AhiraColors.t3),
                    ),
                  ],
                ),
              ),
              Column(
                children: [
                  IconButton(
                    onPressed: busy ? null : onEdit,
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AhiraColors.primary,
                    ),
                  ),
                  IconButton(
                    onPressed: busy
                        ? null
                        : () =>
                            context.read<AppProvider>().toggleReminder(item.id),
                    icon: busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Icon(
                            item.isDone
                                ? Icons.check_circle
                                : Icons.circle_outlined,
                            color: item.isDone
                                ? AhiraColors.primary
                                : AhiraColors.t4,
                          ),
                  ),
                  IconButton(
                    onPressed: busy
                        ? null
                        : () =>
                            context.read<AppProvider>().deleteReminder(item.id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AhiraColors.red,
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
}

(String, String) _splitPlannerTask(String rawTask) {
  final match =
      RegExp(r'^\[(REMINDER|TASK|EVENT)\]\s*(.+)$').firstMatch(rawTask);
  if (match == null) {
    return ('reminder', rawTask);
  }
  return (match.group(1)!.toLowerCase(), match.group(2)!.trim());
}

String _composePlannerTask(String type, String title) {
  return '[${type.toUpperCase()}] ${title.trim()}';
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

Widget _filterRow({
  required List<(String, String, int)> items,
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
                label: Text('${item.$2} (${item.$3})'),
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
