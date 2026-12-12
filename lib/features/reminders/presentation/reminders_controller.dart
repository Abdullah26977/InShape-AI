import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/core_providers.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/reminder_repository.dart';
import '../domain/reminder_settings.dart';

final reminderRepositoryProvider = Provider<ReminderRepository>((ref) {
  return ReminderRepository(localStore: ref.watch(localStoreServiceProvider));
});

final remindersControllerProvider =
    NotifierProvider<RemindersController, ReminderSettings>(
  RemindersController.new,
);

class RemindersController extends Notifier<ReminderSettings> {
  @override
  ReminderSettings build() {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) {
      return const ReminderSettings();
    }
    unawaited(Future<void>.microtask(() => _load(user.uid)));
    return const ReminderSettings();
  }

  Future<void> _load(String uid) async {
    final loaded = await ref.read(reminderRepositoryProvider).load(uid);
    state = loaded;
    ref.read(ttsServiceProvider).setMuted(!loaded.ttsFeedbackEnabled);
    await _syncDeviceNotifications(loaded);
  }

  Future<void> updateSettings(ReminderSettings updated) async {
    final user = ref.read(authControllerProvider).user;
    state = updated;
    ref.read(ttsServiceProvider).setMuted(!updated.ttsFeedbackEnabled);

    if (user != null) {
      await ref.read(reminderRepositoryProvider).save(user.uid, updated);
    }

    await ref.read(notificationServiceProvider).requestPermissions();
    await _syncDeviceNotifications(updated);
  }

  Future<void> _syncDeviceNotifications(ReminderSettings settings) async {
    final plan = ref.read(coachControllerProvider).activePlan;
    final weekdays = plan?.activeTrainingWeekdays ?? const [1, 2, 4, 5];

    await ref.read(notificationServiceProvider).syncSchedule(
          workoutsEnabled: settings.workoutsEnabled,
          workoutHour: settings.workoutHour,
          workoutMinute: settings.workoutMinute,
          activeWeekdays: weekdays,
          mealsEnabled: settings.mealsEnabled,
          hydrationEnabled: settings.hydrationEnabled,
          hydrationIntervalHours: settings.hydrationIntervalHours,
        );
  }

  Future<void> sendTestAlert() async {
    await ref.read(notificationServiceProvider).requestPermissions();
    await ref.read(notificationServiceProvider).showTestNotification();
  }
}
