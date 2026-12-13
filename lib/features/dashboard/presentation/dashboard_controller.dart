import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../ai_coach/presentation/coach_controller.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../nutrition/data/nutrition_repository.dart';
import '../../nutrition/domain/meal_models.dart';
import '../../pose_trainer/data/pose_session_repository.dart';
import '../../pose_trainer/domain/pose_session_models.dart';
import '../../workouts_3d/data/workout_log_repository.dart';
import '../../workouts_3d/domain/workout_session_models.dart';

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

final workoutLogRepositoryProvider = Provider<WorkoutLogRepository>((ref) {
  return WorkoutLogRepository(
    localStore: ref.watch(localStoreServiceProvider),
  );
});

class DashboardState {
  const DashboardState({
    this.meals = const [],
    this.sessions = const [],
    this.dailyLogs = const [],
    this.workoutLogs = const [],
    this.measurements = const [],
    this.todayHabits = const DailyHabitStatus(dateKey: ''),
    this.isLoading = true,
  });

  final List<MealEntry> meals;
  final List<WorkoutSetSummary> sessions;
  final List<DailyBiometricLog> dailyLogs;
  final List<CompletedWorkoutLog> workoutLogs;
  final List<BodyMeasurementLog> measurements;
  final DailyHabitStatus todayHabits;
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

  int get totalRepsAllTime =>
      sessions.fold<int>(0, (sum, s) => sum + s.reps) +
      workoutLogs.fold<int>(0, (sum, w) => sum + w.totalReps);

  double get totalVolumeKg =>
      workoutLogs.fold<double>(0, (sum, w) => sum + w.totalVolumeKg);

  double get todayVolumeKg => workoutLogs
      .where((w) => AppFormatters.dateKey(w.completedAt) == _todayKey)
      .fold<double>(0, (sum, w) => sum + w.totalVolumeKg);

  int get totalCompletedWorkouts => workoutLogs.length;

  int get currentStreakDays {
    final activeKeys = {
      ...sessions.map((s) => AppFormatters.dateKey(s.completedAt)),
      ...meals.map((m) => AppFormatters.dateKey(m.loggedAt)),
      ...workoutLogs.map((w) => AppFormatters.dateKey(w.completedAt)),
    };
    var streak = 0;
    var cursor = DateTime.now();
    while (activeKeys.contains(AppFormatters.dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  bool isWeekdayActive(int weekdayOffsetFromMonday) {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final targetKey = AppFormatters.dateKey(
      monday.add(Duration(days: weekdayOffsetFromMonday)),
    );
    return sessions.any((s) => AppFormatters.dateKey(s.completedAt) == targetKey) ||
        meals.any((m) => AppFormatters.dateKey(m.loggedAt) == targetKey) ||
        workoutLogs.any((w) => AppFormatters.dateKey(w.completedAt) == targetKey);
  }

  double get averageFormAccuracy {
    if (sessions.isEmpty) return 0;
    final total =
        sessions.fold<double>(0, (sum, s) => sum + s.formAccuracyPercent);
    return total / sessions.length;
  }

  int readinessScore({
    required int waterGoalMl,
    required int proteinGoalGrams,
  }) {
    final waterRatio = (todayWaterMl / (waterGoalMl <= 0 ? 2500 : waterGoalMl))
        .clamp(0.0, 1.0);
    final proteinRatio =
        (todayProtein / (proteinGoalGrams <= 0 ? 150 : proteinGoalGrams))
            .clamp(0.0, 1.0);
    final habitRatio = (todayHabits.completedCount / 4.0).clamp(0.0, 1.0);
    final streakBonus = (currentStreakDays.clamp(0, 7) / 7.0);
    final score = 50 +
        (waterRatio * 15) +
        (proteinRatio * 15) +
        (habitRatio * 10) +
        (streakBonus * 10);
    return score.round().clamp(50, 100);
  }

  List<AchievementBadge> badges({required int waterGoalMl, required int proteinGoal}) {
    return [
      AchievementBadge(
        id: 'first_workout',
        title: 'First Session',
        description: 'Complete your first guided workout or AI camera set',
        unlocked: workoutLogs.isNotEmpty || sessions.isNotEmpty,
      ),
      AchievementBadge(
        id: 'form_master',
        title: 'Clean Form 90%+',
        description: 'Score 90% or higher on an AI Camera form session',
        unlocked: sessions.any((s) => s.formAccuracyPercent >= 90),
      ),
      AchievementBadge(
        id: 'hundred_reps',
        title: '100 Reps Club',
        description: 'Log 100 or more total repetitions across sessions',
        unlocked: totalRepsAllTime >= 100,
      ),
      AchievementBadge(
        id: 'streak_3',
        title: '3-Day Momentum',
        description: 'Stay active for 3 days in a row',
        unlocked: currentStreakDays >= 3,
      ),
      AchievementBadge(
        id: 'hydration_pro',
        title: 'Hydration Target',
        description: 'Reach your daily water intake goal',
        unlocked: todayWaterMl >= waterGoalMl,
      ),
      AchievementBadge(
        id: 'protein_hit',
        title: 'Protein Goal Hit',
        description: 'Meet or beat your daily protein target',
        unlocked: todayProtein >= proteinGoal,
      ),
    ];
  }
}

final dashboardControllerProvider =
    NotifierProvider<DashboardController, DashboardState>(
  DashboardController.new,
);

class DashboardController extends Notifier<DashboardState> {
  final _uuid = const Uuid();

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
    final workoutRepo = ref.read(workoutLogRepositoryProvider);
    final todayKey = AppFormatters.dateKey(DateTime.now());

    final results = await Future.wait([
      nutritionRepo.loadMeals(uid),
      poseRepo.loadSessions(uid),
      nutritionRepo.loadDailyLogs(uid),
      workoutRepo.loadWorkouts(uid),
      workoutRepo.loadMeasurements(uid),
      workoutRepo.loadDailyHabits(uid, todayKey),
    ]);

    state = DashboardState(
      meals: results[0] as List<MealEntry>,
      sessions: results[1] as List<WorkoutSetSummary>,
      dailyLogs: results[2] as List<DailyBiometricLog>,
      workoutLogs: results[3] as List<CompletedWorkoutLog>,
      measurements: results[4] as List<BodyMeasurementLog>,
      todayHabits: results[5] as DailyHabitStatus,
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

  Future<void> logMeasurement(BodyMeasurementLog measurement) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    await ref
        .read(workoutLogRepositoryProvider)
        .saveMeasurement(uid, measurement);
    await logWeight(measurement.weightKg);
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

  Future<void> saveCompletedWorkout(CompletedWorkoutLog log) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    await ref.read(workoutLogRepositoryProvider).saveWorkout(uid, log);
    await refresh(uid);
  }

  Future<void> toggleHabit(String habitKey) async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;
    final todayKey = AppFormatters.dateKey(DateTime.now());
    final current = state.todayHabits.dateKey == todayKey
        ? state.todayHabits
        : DailyHabitStatus(dateKey: todayKey);

    final updated = switch (habitKey) {
      'creatine' => current.copyWith(creatineDone: !current.creatineDone),
      'steps' => current.copyWith(stepsDone: !current.stepsDone),
      'sleep' => current.copyWith(sleepDone: !current.sleepDone),
      'mobility' => current.copyWith(mobilityDone: !current.mobilityDone),
      _ => current,
    };

    await ref
        .read(workoutLogRepositoryProvider)
        .saveDailyHabits(uid, updated);
    await refresh(uid);
  }

  /// Populates 7 days of realistic training, meal, and weight check-in samples for quick demos.
  Future<void> loadDemoHistory() async {
    final uid = ref.read(authControllerProvider).user?.uid;
    if (uid == null) return;

    final nutritionRepo = ref.read(nutritionRepositoryProvider);
    final poseRepo = ref.read(poseSessionRepositoryProvider);
    final workoutRepo = ref.read(workoutLogRepositoryProvider);
    final profile = ref.read(coachControllerProvider).profile;
    final baseWeight = profile?.weightKg ?? 75.0;
    final now = DateTime.now();

    for (var d = 6; d >= 0; d--) {
      final day = now.subtract(Duration(days: d));
      final key = AppFormatters.dateKey(day);
      await nutritionRepo.upsertDailyLog(
        uid,
        dateKey: key,
        waterDeltaMl: 2000 + (d % 3) * 250,
        weightKg: double.parse((baseWeight + (d * 0.12)).toStringAsFixed(1)),
      );

      await nutritionRepo.addMeal(
        uid,
        MealEntry(
          id: _uuid.v4(),
          mealName: d.isEven ? 'Grilled Chicken & Rice' : 'Steak & Eggs Plate',
          mealType: MealType.lunch,
          items: const [],
          portionMultiplier: 1.0,
          calories: 640 + (d * 25),
          proteinGrams: 52,
          carbsGrams: 58,
          fatsGrams: 18,
          healthScore: 90,
          coachTip: 'High protein recovery meal.',
          loggedAt: day,
        ),
      );

      if (d % 2 == 0) {
        await poseRepo.saveSession(
          uid,
          WorkoutSetSummary(
            id: _uuid.v4(),
            exerciseId: d == 0 ? 'squat' : 'pushup',
            exerciseName: d == 0 ? 'Bodyweight Squat' : 'Strict Push-Up',
            reps: 14,
            targetReps: 12,
            formAccuracyPercent: (88 + (6 - d) * 1.5).clamp(80, 98),
            caloriesBurned: 6.3,
            durationSeconds: 58,
            formIssues: const [],
            completedAt: day,
          ),
        );

        await workoutRepo.saveWorkout(
          uid,
          CompletedWorkoutLog(
            id: _uuid.v4(),
            title: d == 0 ? 'Lower Body Power' : 'Upper Body Push',
            focus: d == 0 ? 'Quads, Glutes & Core' : 'Chest & Shoulders',
            durationSeconds: 2140,
            totalSets: 10,
            totalReps: 112,
            totalVolumeKg: 2840 + (6 - d) * 120,
            caloriesBurned: 265,
            exerciseIds: d == 0
                ? const ['squat', 'lunge', 'plank']
                : const ['pushup', 'shoulder_press', 'bench_press'],
            completedAt: day,
          ),
        );
      }
    }

    await refresh(uid);
  }
}
