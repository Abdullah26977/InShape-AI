import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../../core/theme/neon_components.dart';
import '../../../core/utils/metabolic_calculator.dart';
import '../../ai_coach/domain/fitness_profile.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../dashboard/presentation/dashboard_controller.dart';
import 'reminders_controller.dart';

class RemindersSettingsScreen extends ConsumerWidget {
  const RemindersSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(remindersControllerProvider);
    final authUser = ref.watch(authControllerProvider).user;
    final coachState = ref.watch(coachControllerProvider);
    final profile = coachState.profile;
    final notifier = ref.read(remindersControllerProvider.notifier);

    final formattedTime = TimeOfDay(
      hour: settings.workoutHour,
      minute: settings.workoutMinute,
    ).format(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile & Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            110,
          ),
          children: [
            // Athlete Profile Card
            if (profile != null) ...[
              AthleticCard(
                gradient: AppColors.forestHeroGradient,
                borderColor: AppColors.forestGlow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.displayName,
                                style: AppTypography.displayTitle(fontSize: 20),
                              ),
                              Text(
                                '${profile.goal.label} • ${profile.environment.label}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.emerald,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => unawaited(
                            _showEditProfileSheet(context, ref, profile),
                          ),
                          icon: const Icon(
                            Icons.edit_rounded,
                            size: 16,
                            color: AppColors.gold,
                          ),
                          label: const Text(
                            'Edit',
                            style: TextStyle(color: AppColors.gold),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        MetricPill(
                          label: 'WEIGHT',
                          value: '${profile.weightKg.toStringAsFixed(1)} kg',
                          accentColor: AppColors.gold,
                        ),
                        MetricPill(
                          label: 'GOAL WEIGHT',
                          value: '${profile.targetWeightKg.toStringAsFixed(1)} kg',
                          accentColor: AppColors.emerald,
                        ),
                        MetricPill(
                          label: 'CALORIES',
                          value: '${profile.dailyCalories} kcal',
                          accentColor: AppColors.goldBright,
                        ),
                        MetricPill(
                          label: 'DAYS / WK',
                          value: '${profile.daysPerWeek} days',
                          accentColor: AppColors.emeraldSoft,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],

            // Gym Tools & Calculators Launcher
            AthleticCard(
              borderColor: AppColors.gold.withValues(alpha: 0.4),
              onTap: () => unawaited(context.push('/tools')),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.deepForest,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: const Icon(
                      Icons.calculate_rounded,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gym Tools & Calculators',
                          style: AppTypography.displayTitle(fontSize: 16),
                        ),
                        const Text(
                          'HIIT Timer • 1RM Strength • Barbell Plate Loader • Body Fat %',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Daily Reminders
            AthleticCard(
              borderColor: AppColors.forestGlow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DAILY REMINDERS',
                    style: AppTypography.displayTitle(
                      fontSize: 13,
                      color: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.gold,
                    title: const Text('Workout Reminders'),
                    subtitle: const Text(
                      'Reminds you on your active training days',
                    ),
                    value: settings.workoutsEnabled,
                    onChanged: (v) {
                      AppHaptics.selection();
                      unawaited(
                        notifier.updateSettings(
                          settings.copyWith(workoutsEnabled: v),
                        ),
                      );
                    },
                  ),
                  if (settings.workoutsEnabled)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.schedule_rounded,
                        color: AppColors.gold,
                      ),
                      title: const Text('Reminder Time'),
                      trailing: Text(
                        formattedTime,
                        style: AppTypography.monoMetric(
                          fontSize: 15,
                          color: AppColors.gold,
                        ),
                      ),
                      onTap: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: TimeOfDay(
                            hour: settings.workoutHour,
                            minute: settings.workoutMinute,
                          ),
                        );
                        if (picked != null) {
                          await notifier.updateSettings(
                            settings.copyWith(
                              workoutHour: picked.hour,
                              workoutMinute: picked.minute,
                            ),
                          );
                        }
                      },
                    ),
                  const Divider(height: AppSpacing.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.gold,
                    title: const Text('Meal Check-In Alerts'),
                    subtitle: const Text(
                      'Breakfast (8:30 AM), Lunch (1:00 PM), Dinner (7:30 PM)',
                    ),
                    value: settings.mealsEnabled,
                    onChanged: (v) {
                      AppHaptics.selection();
                      unawaited(
                        notifier.updateSettings(
                          settings.copyWith(mealsEnabled: v),
                        ),
                      );
                    },
                  ),
                  const Divider(height: AppSpacing.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.emerald,
                    title: const Text('Water Reminders'),
                    subtitle: Text(
                      'Every ${settings.hydrationIntervalHours} hours (8:00 AM - 8:00 PM)',
                    ),
                    value: settings.hydrationEnabled,
                    onChanged: (v) {
                      AppHaptics.selection();
                      unawaited(
                        notifier.updateSettings(
                          settings.copyWith(hydrationEnabled: v),
                        ),
                      );
                    },
                  ),
                  if (settings.hydrationEnabled) ...[
                    const SizedBox(height: AppSpacing.xs),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 1, label: Text('1h')),
                        ButtonSegment(value: 2, label: Text('2h')),
                        ButtonSegment(value: 3, label: Text('3h')),
                        ButtonSegment(value: 4, label: Text('4h')),
                      ],
                      selected: {settings.hydrationIntervalHours},
                      onSelectionChanged: (sel) {
                        AppHaptics.selection();
                        unawaited(
                          notifier.updateSettings(
                            settings.copyWith(hydrationIntervalHours: sel.first),
                          ),
                        );
                      },
                    ),
                  ],
                  const Divider(height: AppSpacing.lg),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.gold,
                    title: const Text('Voice Form Coaching'),
                    subtitle: const Text(
                      'Spoken tips while using the AI Camera Coach',
                    ),
                    value: settings.ttsFeedbackEnabled,
                    onChanged: (v) {
                      AppHaptics.selection();
                      unawaited(
                        notifier.updateSettings(
                          settings.copyWith(ttsFeedbackEnabled: v),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        AppHaptics.light();
                        unawaited(notifier.sendTestAlert());
                      },
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Send Test Alert'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // AI & Account
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI & ACCOUNT',
                    style: AppTypography.displayTitle(
                      fontSize: 13,
                      color: AppColors.emerald,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.key_rounded, color: AppColors.gold),
                    title: const Text('Gemini AI Key'),
                    subtitle: Text(
                      AppConfig.hasGeminiApiKey
                          ? 'Active (API key connected)'
                          : 'Offline AI active — tap to enter key',
                    ),
                    onTap: () => unawaited(_showGeminiKeyDialog(context)),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.auto_graph_rounded,
                      color: AppColors.emerald,
                    ),
                    title: const Text('Load 7-Day Sample Progress'),
                    subtitle: const Text(
                      'Populate sample meals & workouts to preview charts',
                    ),
                    onTap: () {
                      AppHaptics.medium();
                      unawaited(
                        ref
                            .read(dashboardControllerProvider.notifier)
                            .loadDemoHistory(),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Loaded 7 days of sample data!'),
                        ),
                      );
                    },
                  ),
                  if (authUser != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_outline_rounded),
                      title: Text(authUser.displayName),
                      subtitle: Text(
                        authUser.isLocalDemo
                            ? 'Demo Account (${authUser.email})'
                            : authUser.email,
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.coralRed,
                        side: const BorderSide(color: AppColors.coralRed),
                      ),
                      onPressed: () {
                        AppHaptics.medium();
                        unawaited(
                          ref.read(authControllerProvider.notifier).signOut(),
                        );
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Sign Out'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditProfileSheet(
    BuildContext context,
    WidgetRef ref,
    FitnessProfile profile,
  ) async {
    final nameCtrl = TextEditingController(text: profile.displayName);
    var goal = profile.goal;
    var env = profile.environment;
    var activity = profile.activityLevel;
    var weight = profile.weightKg;
    var targetWeight = profile.targetWeightKg;
    var days = profile.daysPerWeek;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final inset = MediaQuery.of(ctx).viewInsets.bottom;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              inset + AppSpacing.lg,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Edit Profile & Rebuild Plan',
                    style: AppTypography.displayTitle(fontSize: 19),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Your Name'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Main Goal',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: FitnessGoal.values.map((g) {
                      final sel = g == goal;
                      return ChoiceChip(
                        label: Text(g.label),
                        selected: sel,
                        selectedColor: AppColors.gold,
                        labelStyle: TextStyle(
                          color: sel ? AppColors.obsidian : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setSheetState(() => goal = g),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const Text(
                    'Workout Gear',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: WorkoutEnvironment.values.map((e) {
                      final sel = e == env;
                      return ChoiceChip(
                        label: Text(e.label),
                        selected: sel,
                        selectedColor: AppColors.emerald,
                        labelStyle: TextStyle(
                          color: sel ? AppColors.obsidian : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        onSelected: (_) => setSheetState(() => env = e),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  DropdownButtonFormField<ActivityLevel>(
                    initialValue: activity,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Daily Activity Level',
                      isDense: true,
                    ),
                    items: ActivityLevel.values
                        .map(
                          (lvl) => DropdownMenuItem(
                            value: lvl,
                            child: Text(
                              lvl.label,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => activity = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Current Weight'),
                      Text(
                        '${weight.toStringAsFixed(1)} kg',
                        style: AppTypography.monoMetric(
                          fontSize: 14,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: weight.clamp(40.0, 160.0),
                    min: 40,
                    max: 160,
                    divisions: 120,
                    activeColor: AppColors.gold,
                    onChanged: (v) => setSheetState(() => weight = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Goal Weight'),
                      Text(
                        '${targetWeight.toStringAsFixed(1)} kg',
                        style: AppTypography.monoMetric(
                          fontSize: 14,
                          color: AppColors.emerald,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: targetWeight.clamp(40.0, 160.0),
                    min: 40,
                    max: 160,
                    divisions: 120,
                    activeColor: AppColors.emerald,
                    onChanged: (v) => setSheetState(() => targetWeight = v),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Workout Days / Week'),
                      Text(
                        '$days days',
                        style: AppTypography.monoMetric(
                          fontSize: 14,
                          color: AppColors.gold,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: days.toDouble(),
                    min: 1,
                    max: 7,
                    divisions: 6,
                    activeColor: AppColors.gold,
                    onChanged: (v) => setSheetState(() => days = v.round()),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      unawaited(
                        ref
                            .read(coachControllerProvider.notifier)
                            .updateProfileAndRebuildPlan(
                              displayName: nameCtrl.text,
                              goal: goal,
                              weightKg: weight,
                              targetWeightKg: targetWeight,
                              activityLevel: activity,
                              environment: env,
                              daysPerWeek: days,
                            ),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Profile saved & 7-day plan updated!'),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Save & Update Plan'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
  }

  Future<void> _showGeminiKeyDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.charcoal,
        title: const Text('Connect Gemini AI Key'),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: 'Paste key (AIza...)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              AppConfig.setRuntimeGeminiKeyOverride(controller.text);
              Navigator.of(context).pop();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
