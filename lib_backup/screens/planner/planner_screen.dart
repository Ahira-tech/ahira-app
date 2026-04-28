import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/theme.dart';
import '../../providers/app_provider.dart';
import '../../models/reminder.dart';
import '../../widgets/common_widgets.dart';

class PlannerScreen extends StatefulWidget {
  const PlannerScreen({super.key});
  @override
  State<PlannerScreen> createState() => _PlannerScreenState();
}

class _PlannerScreenState extends State<PlannerScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AppProvider>();
    final todayStr = DateFormat('yyyy-MM-dd').format(_selected);
    final dayRems = prov.reminders.where((r) => r.date == todayStr).toList();
    final noDate = prov.reminders
        .where((r) => r.date == null && r.completed == 0)
        .toList();

    return Container(
      decoration: BoxDecoration(gradient: ahiraSoftGradient),
      child: SafeArea(
        child: Column(
          children: [
            // ── Header ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('My Planner', style: ahiraHeading(20)),
                      Text(
                        DateFormat('EEEE, d MMM').format(DateTime.now()),
                        style: ahiraBody(12, color: AhiraColors.t3),
                      ),
                    ],
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _showAddTask(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: ahiraGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AhiraColors.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        '+ Add',
                        style: ahiraHeading(13, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Calendar ──────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(12),
              child: GlassCard(
                padding: const EdgeInsets.all(8),
                child: TableCalendar(
                  firstDay: DateTime.now().subtract(const Duration(days: 365)),
                  lastDay: DateTime.now().add(const Duration(days: 365)),
                  focusedDay: _focused,
                  selectedDayPredicate: (d) => isSameDay(_selected, d),
                  onDaySelected: (sel, foc) => setState(() {
                    _selected = sel;
                    _focused = foc;
                  }),
                  eventLoader: (day) {
                    final ds = DateFormat('yyyy-MM-dd').format(day);
                    return prov.reminders.where((r) => r.date == ds).toList();
                  },
                  calendarStyle: CalendarStyle(
                    selectedDecoration: const BoxDecoration(
                      color: AhiraColors.primary,
                      shape: BoxShape.circle,
                    ),
                    todayDecoration: BoxDecoration(
                      color: AhiraColors.primary.withValues(alpha: 0.25),
                      shape: BoxShape.circle,
                    ),
                    markerDecoration: const BoxDecoration(
                      color: AhiraColors.accent,
                      shape: BoxShape.circle,
                    ),
                    markersMaxCount: 3,
                  ),
                  headerStyle: HeaderStyle(
                    formatButtonVisible: false,
                    titleCentered: true,
                    titleTextStyle: ahiraHeading(14),
                    leftChevronIcon: const Icon(
                      Icons.chevron_left,
                      color: AhiraColors.primary,
                    ),
                    rightChevronIcon: const Icon(
                      Icons.chevron_right,
                      color: AhiraColors.primary,
                    ),
                  ),
                ),
              ),
            ),

            // ── Task list ─────────────────────────────────
            Expanded(
              child: prov.loadingRems
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AhiraColors.primary,
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      children: [
                        if (dayRems.isEmpty && noDate.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 24),
                            child: EmptyState(
                              emoji: '📅',
                              title: 'No tasks this day',
                              subtitle: 'Tap + Add to create a task',
                            ),
                          )
                        else ...[
                          if (dayRems.isNotEmpty) ...[
                            SectionLabel(
                              '📅 ${DateFormat("d MMM").format(_selected)}',
                            ),
                            ...dayRems.map((r) => _TaskCard(reminder: r)),
                          ],
                          if (noDate.isNotEmpty) ...[
                            const SectionLabel('📋 No date set'),
                            ...noDate.map((r) => _TaskCard(reminder: r)),
                          ],
                        ],
                        if (prov.completedTasks.isNotEmpty) ...[
                          const SectionLabel('✅ Completed'),
                          ...prov.completedTasks.map(
                            (r) => _TaskCard(reminder: r, dimmed: true),
                          ),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddTask(BuildContext context) {
    final taskCtrl = TextEditingController();
    DateTime? pickedDate;
    TimeOfDay? pickedTime;
    String priority = 'normal';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx2, setModal) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(sheetCtx2).viewInsets.bottom,
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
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
                  Text('New Task', style: ahiraHeading(18)),
                  const SizedBox(height: 16),

                  TextField(
                    controller: taskCtrl,
                    autofocus: true,
                    decoration: const InputDecoration(
                      labelText: 'Task name',
                      hintText: 'What needs to be done?',
                      prefixIcon: Icon(Icons.task_alt_outlined),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    children: [
                      // Date picker
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            final d = await showDatePicker(
                              context: sheetCtx2,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now().subtract(
                                const Duration(days: 1),
                              ),
                              lastDate: DateTime.now().add(
                                const Duration(days: 365),
                              ),
                            );
                            if (d != null) setModal(() => pickedDate = d);
                          },
                          child: _PickerBox(
                            icon: Icons.calendar_today_outlined,
                            label: pickedDate == null
                                ? 'Date'
                                : DateFormat('d MMM').format(pickedDate!),
                            hasValue: pickedDate != null,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Time picker
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            final t = await showTimePicker(
                              context: sheetCtx2,
                              initialTime: TimeOfDay.now(),
                            );
                            if (t != null) setModal(() => pickedTime = t);
                          },
                          child: _PickerBox(
                            icon: Icons.schedule_outlined,
                            label: pickedTime == null
                                ? 'Time'
                                : pickedTime!.format(sheetCtx2),
                            hasValue: pickedTime != null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Priority chips
                  Row(
                    children: ['normal', 'high', 'low'].map((p) {
                      final isSelected = priority == p;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setModal(() => priority = p),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AhiraColors.primary
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? AhiraColors.primary
                                    : AhiraColors.primary3.withValues(
                                        alpha: 0.3,
                                      ),
                              ),
                            ),
                            child: Text(
                              p[0].toUpperCase() + p.substring(1),
                              style: ahiraBody(
                                12,
                                color: isSelected
                                    ? Colors.white
                                    : AhiraColors.t2,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  GradientButton(
                    label: 'Save Task',
                    onTap: () async {
                      if (taskCtrl.text.trim().isEmpty) return;
                      String? dateStr;
                      String? timeStr;
                      if (pickedDate != null) {
                        dateStr = DateFormat('yyyy-MM-dd').format(pickedDate!);
                      }
                      if (pickedTime != null) {
                        final h = pickedTime!.hour.toString().padLeft(2, '0');
                        final m = pickedTime!.minute.toString().padLeft(2, '0');
                        timeStr = '$h:$m';
                      }
                      final ok = await context.read<AppProvider>().addReminder(
                        task: taskCtrl.text.trim(),
                        date: dateStr,
                        time: timeStr,
                        priority: priority,
                      );
                      if (ok && context.mounted) Navigator.pop(context);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Picker box ────────────────────────────────────────────────
class _PickerBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool hasValue;
  const _PickerBox({
    required this.icon,
    required this.label,
    required this.hasValue,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: hasValue
              ? AhiraColors.primary.withValues(alpha: 0.4)
              : AhiraColors.primary3.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: hasValue ? AhiraColors.primary : AhiraColors.t3,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: ahiraBody(
              13,
              color: hasValue ? AhiraColors.t1 : AhiraColors.t4,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Task card ─────────────────────────────────────────────────
class _TaskCard extends StatelessWidget {
  final Reminder reminder;
  final bool dimmed;
  const _TaskCard({required this.reminder, this.dimmed = false});

  @override
  Widget build(BuildContext context) {
    final prov = context.read<AppProvider>();
    final isDone = reminder.isDone;

    return Opacity(
      opacity: dimmed ? 0.55 : 1.0,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GlassCard(
          child: Row(
            children: [
              // Priority dot
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: reminder.priority == 'high'
                      ? AhiraColors.red
                      : reminder.priority == 'low'
                      ? AhiraColors.t4
                      : AhiraColors.primary3,
                  shape: BoxShape.circle,
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reminder.task,
                      style: ahiraHeading(14).copyWith(
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        color: isDone ? AhiraColors.t3 : AhiraColors.t1,
                      ),
                    ),
                    if (reminder.date != null || reminder.time != null)
                      Text(
                        [
                          if (reminder.date != null) '📅 ${reminder.date}',
                          if (reminder.time != null) '⏰ ${reminder.time}',
                        ].join('  '),
                        style: ahiraBody(11, color: AhiraColors.t3),
                      ),
                  ],
                ),
              ),
              // Toggle
              GestureDetector(
                onTap: () => prov.toggleReminder(reminder.id),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: isDone ? AhiraColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isDone
                          ? AhiraColors.primary
                          : AhiraColors.primary3.withValues(alpha: 0.4),
                    ),
                  ),
                  child: isDone
                      ? const Icon(Icons.check, color: Colors.white, size: 16)
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              // Delete
              GestureDetector(
                onTap: () => prov.deleteReminder(reminder.id),
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: AhiraColors.red.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: AhiraColors.red,
                    size: 16,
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
