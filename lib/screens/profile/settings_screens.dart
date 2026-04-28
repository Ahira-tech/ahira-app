import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/app_provider.dart';

class ProfileDetailsScreen extends StatefulWidget {
  const ProfileDetailsScreen({super.key});

  @override
  State<ProfileDetailsScreen> createState() => _ProfileDetailsScreenState();
}

class _ProfileDetailsScreenState extends State<ProfileDetailsScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  Timer? _debounce;
  late final AppProvider _provider;

  @override
  void initState() {
    super.initState();
    _provider = context.read<AppProvider>();
    final user = _provider.user;
    _nameController.text = user?.name ?? '';
    _emailController.text = user?.email ?? '';
    _nameController.addListener(_saveDebounced);
    _emailController.addListener(_saveDebounced);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _saveDebounced() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) {
        return;
      }
      await _provider.updateProfileDetails(
        name: _nameController.text,
        email: _emailController.text,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          children: [
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
            const SizedBox(height: 10),
            Text(
              'Changes save automatically.',
              style: ahiraBody(12, color: AhiraColors.t3),
            ),
          ],
        ),
      ),
    );
  }
}

class PeriodSettingsScreen extends StatelessWidget {
  const PeriodSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final formatted =
        provider.lastPeriodDate == null ? 'Not set' : provider.lastPeriodDate!;
    final saving = provider.savingPeriodSettings;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Period Settings')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _settingsCard(
              title: 'Last period start date',
              subtitle: formatted,
              trailing: TextButton(
                onPressed: saving
                    ? null
                    : () async {
                        final initialDate =
                            DateTime.tryParse(provider.lastPeriodDate ?? '') ??
                                DateTime.now();
                        final picked = await _showSafeDatePicker(
                          context,
                          initialDate: initialDate,
                          firstDate: DateTime.now()
                              .subtract(const Duration(days: 365)),
                          lastDate: DateTime.now(),
                        );
                        if (picked == null || !context.mounted) {
                          return;
                        }
                        await provider.savePeriodDate(
                          DateFormat('yyyy-MM-dd').format(picked),
                          cycle: provider.cycleLength,
                        );
                      },
                child: const Text('Change'),
              ),
            ),
            const SizedBox(height: 14),
            _settingsCard(
              title: 'Cycle length',
              subtitle: '${provider.cycleLength} days',
              trailing: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: TextField(
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    hintText: '21-45',
                    isDense: true,
                  ),
                  onSubmitted: (value) {
                    if (saving) {
                      return;
                    }
                    final parsed = int.tryParse(value.trim());
                    if (parsed == null) {
                      return;
                    }
                    provider.savePeriodDate(
                      provider.lastPeriodDate ??
                          DateFormat('yyyy-MM-dd').format(DateTime.now()),
                      cycle: parsed.clamp(21, 45),
                    );
                  },
                ),
              ),
            ),
            if (saving) ...[
              const SizedBox(height: 10),
              Text(
                'Saving period settings...',
                style: ahiraBody(12, color: AhiraColors.t3),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _settingsCard({
    required String title,
    required String subtitle,
    required Widget trailing,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ahiraHeading(14)),
                const SizedBox(height: 3),
                Text(subtitle, style: ahiraBody(12, color: AhiraColors.t3)),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }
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

class WaterGoalSettingsScreen extends StatefulWidget {
  const WaterGoalSettingsScreen({super.key});

  @override
  State<WaterGoalSettingsScreen> createState() =>
      _WaterGoalSettingsScreenState();
}

class _WaterGoalSettingsScreenState extends State<WaterGoalSettingsScreen> {
  bool _useLiters = false;
  final _controller = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final provider = context.read<AppProvider>();
    _controller.text = provider.waterTarget.toString();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final provider = context.read<AppProvider>();
    if (_useLiters) {
      final liters = double.tryParse(_controller.text.trim());
      if (liters != null) {
        await provider.setWaterTargetLiters(liters);
      }
    } else {
      final glasses = int.tryParse(_controller.text.trim());
      if (glasses != null) {
        await provider.setWaterTargetGlasses(glasses);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final saving = provider.savingWaterGoal;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(title: const Text('Daily Water Goal')),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Glasses'),
                  selected: !_useLiters,
                  onSelected: (_) {
                    setState(() {
                      _useLiters = false;
                      _controller.text = provider.waterTarget.toString();
                    });
                  },
                ),
                ChoiceChip(
                  label: const Text('Liters'),
                  selected: _useLiters,
                  onSelected: (_) {
                    setState(() {
                      _useLiters = true;
                      _controller.text =
                          provider.waterTargetLiters.toStringAsFixed(2);
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _controller,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: _useLiters ? 'Liters per day' : 'Glasses per day',
              ),
              onChanged: saving ? null : (_) => _save(),
            ),
            const SizedBox(height: 8),
            Text(
              saving ? 'Saving water goal...' : 'Saved instantly.',
              style: ahiraBody(12, color: AhiraColors.t3),
            ),
          ],
        ),
      ),
    );
  }
}
