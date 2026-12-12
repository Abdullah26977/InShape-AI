import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/domain/meal_models.dart';
import '../../pose_trainer/data/pose_session_repository.dart';
import '../../pose_trainer/domain/pose_session_models.dart';

final nutritionRepositoryProvider = Provider<NutritionRepository>((ref) {
  return NutritionRepository(
    localStore: ref.watch(localStoreServiceProvider),
  );
});

final poseSessionRepositoryProvider = Provider<PoseSessionRepository>((ref) {
  return PoseSessionRepository(
    localStore: ref.watch(localStoreServiceProvider),
  );
});

class DashboardState {
  const DashboardState({
    this.meals = const [],
    this.sessions = const [],
    this.dailyLogs = const [],
    this.isLoading = true,
  });

  final List<MealEntry> meals;
  final List<WorkoutSetSummary> sessions;
  final List<DailyBiometricLog> dailyLogs;
  final bool isLoading;

  String get _todayKey => AppFormatters.dateKey(DateTime.now());

  List<MealEntry> get todayMeals =>
      meals.where((m) => AppFormatters.dateKey(m.loggedAt) == _todayKey).toList();

  int get todayCalories =>
      todayMeals.fold<int>(0, (sum, m) => sum + m.calories);

  double get todayProtein =>
      todayMeals.fold<double>(0, (sum, m) => sum + m.proteinGrams);

  double get todayCarbs =>
      todayMeals.fold<double>(0, (sum, m) => sum + m.carbsGrams);

  double get todayFats =>
      todayMeals.fold<double>(0, (sum, m) => sum + m.fatsGrams);

  int get todayWaterMl {
    for (final log in dailyLogs) {
      if (log.dateKey == _todayKey) return log.waterMl;
    }
    return 0;
  }

  int get todayReps => sessions
      .where((s) => AppFormatters.dateKey(s.completedAt) == _todayKey)
      .fold<int>(0, (sum, s) => sum + s.reps);

  int get currentStreakDays {
    final activeKeys = {
      ...sessions.map((s) => AppFormatters.dateKey(s.completedAt)),
      ...meals.map((m) => AppFormatters.dateKey(m.loggedAt)),
    };
    var streak = 0;
    var cursor = DateTime.now();
    while (activeKeys.contains(AppFormatters.dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  double get averageFormAccuracy {
    if (sessions.isEmpty) return 0;
    final total =
        sessions.fold<double>(0, (sum, s) => sum + s.formAccuracyPercent);
    return total / sessions.length;
  }
}

final dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardState>(
  DashboardController.new,
);

class DashboardController extends Notifier<DashboardState> {
  @override
  DashboardState build() {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) {
      return const DashboardState(isLoading: false);
    }
    unawaited(Future<void>.microtask(() => refresh(user.uid)));
    return const DashboardState(isLoading: true);
  }

  Future<void> refresh([String? uidOverride]) async {
    final uid = uidOverride ?? ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;

    final nutritionRepo = ref.read(nutritionRepositoryProvider);
    final poseRepo = ref.read(poseSessionRepositoryProvider);

    final results = await Future.wait([
      nutritionRepo.loadMeals(uid),
      poseRepo.loadSessions(uid),
      nutritionRepo.loadDailyLogs(uid),
    ]);

    state = DashboardState(
      meals: results[0] as List<MealEntry>,
      sessions: results[1] as List<WorkoutSetSummary>,
      dailyLogs: results[2] as List<DailyBiometricLog>,
      isLoading: false,
    );
  }

  Future<void> addWater(int deltaMl) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    final key = AppFormatters.dateKey(DateTime.now());
    await ref
        .read(nutritionRepositoryProvider)
        .upsertDailyLog(uid, dateKey: key, waterDeltaMl: deltaMl);
    await refresh(uid);
  }

  Future<void> logWeight(double weightKg) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    final key = AppFormatters.dateKey(DateTime.now());
    await ref
        .read(nutritionRepositoryProvider)
        .upsertDailyLog(uid, dateKey: key, weightKg: weightKg);
    final profile = ref.read(coachControllerProvider).profile;
    if (profile != null) {
      await ref
          .read(planRepositoryProvider)
          .saveProfile(profile.copyWith(weightKg: weightKg));
    }
    await refresh(uid);
  }

  Future<void> addMeal(MealEntry meal) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    await ref.read(nutritionRepositoryProvider).addMeal(uid, meal);
    await refresh(uid);
  }

  Future<void> deleteMeal(String mealId) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    await ref.read(nutritionRepositoryProvider).deleteMeal(uid, mealId);
    await refresh(uid);
  }

  Future<void> recordWorkoutSession(WorkoutSetSummary session) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    await ref.read(poseSessionRepositoryProvider).saveSession(uid, session);
    await refresh(uid);
  }
}
