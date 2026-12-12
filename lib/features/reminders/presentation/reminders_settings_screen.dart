import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/glassmorphic_widgets.dart';
import '../../auth/presentation/auth_controller.dart';
import 'reminders_controller.dart';

class RemindersSettingsScreen extends ConsumerWidget {
  const RemindersSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(remindersControllerProvider);
    final authUser = ref.watch(authControllerProvider).user;
    final notifier = ref.read(remindersControllerProvider.notifier);

    final formattedTime = TimeOfDay(
      hour: settings.workoutHour,
      minute: settings.workoutMinute,
    ).format(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Habit & Settings'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            100,
          ),
          children: [
            AthleticCard(
              borderColor: AppColors.voltLime.withValues(alpha: 0.3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OFFLINE-FIRST HABIT ENGINE',
                    style: AppTypography.displayTitle(
                      fontSize: 13,
                      color: AppColors.cyberCyan,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: AppColors.voltLime,
                    title: const Text('Scheduled Workout Alerts'),
                    subtitle: const Text(
                      'Synced automatically to your active training split days',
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
                        color: AppColors.voltLime,
                      ),
                      title: const Text('Workout Reminder Time'),
                      trailing: Text(
                        formattedTime,
                        style: AppTypography.monoMetric(
                          fontSize: 15,
                          color: AppColors.voltLime,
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
                    activeThumbColor: AppColors.voltLime,
                    title: const Text('Meal Logging Nudges'),
                    subtitle: const Text(
                      'Breakfast (08:30), Lunch (13:00), and Dinner (19:30)',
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
                    activeThumbColor: AppColors.cyberCyan,
                    title: const Text('Hydration Reminders'),
                    subtitle: Text(
                      'Every ${settings.hydrationIntervalHours} hours (08:00 - 20:00)',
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
                    activeThumbColor: AppColors.voltLime,
                    title: const Text('Real-Time Voice Form Coaching'),
                    subtitle: const Text(
                      'Spoken posture cues during Pose Trainer sets',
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
                      label: const Text('Send Test Notification'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AthleticCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'AI & ACCOUNT',
                    style: AppTypography.displayTitle(
                      fontSize: 13,
                      color: AppColors.cyberCyan,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.key_rounded, color: AppColors.cyberCyan),
                    title: const Text('Gemini Vision & Coach Key'),
                    subtitle: Text(
                      AppConfig.hasGeminiApiKey
                          ? 'Active (runtime / dart-define configured)'
                          : 'Offline fallback active — tap to enter session key',
                    ),
                    onTap: () => unawaited(_showGeminiKeyDialog(context)),
                  ),
                  if (authUser != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person_outline_rounded),
                      title: Text(authUser.displayName),
                      subtitle: Text(
                        authUser.isLocalDemo
                            ? 'Local Demo Mode (${authUser.email})'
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

  Future<void> _showGeminiKeyDialog(BuildContext context) async {
    final controller = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.charcoal,
        title: const Text('Session Gemini API Key'),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(
            hintText: 'AIza... (or pass --dart-define=GEMINI_API_KEY)',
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
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    controller.dispose();
  }
}
