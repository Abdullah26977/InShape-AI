import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/services/core_providers.dart';
import '../../../core/utils/metabolic_calculator.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/plan_repository.dart';
import '../domain/coach_message.dart';
import '../domain/fitness_profile.dart';
import '../domain/workout_plan.dart';

class CoachState {
  const CoachState({
    this.profile,
    this.activePlan,
    this.messages = const [],
    this.isLoading = true,
    this.isGeneratingPlan = false,
    this.isSendingMessage = false,
  });

  final FitnessProfile? profile;
  final WorkoutPlan? activePlan;
  final List<CoachMessage> messages;
  final bool isLoading;
  final bool isGeneratingPlan;
  final bool isSendingMessage;

  bool get needsOnboarding => profile == null || !profile!.onboardingCompleted;

  CoachState copyWith({
    FitnessProfile? profile,
    bool clearProfile = false,
    WorkoutPlan? activePlan,
    bool clearPlan = false,
    List<CoachMessage>? messages,
    bool? isLoading,
    bool? isGeneratingPlan,
    bool? isSendingMessage,
  }) {
    return CoachState(
      profile: clearProfile ? null : (profile ?? this.profile),
      activePlan: clearPlan ? null : (activePlan ?? this.activePlan),
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isGeneratingPlan: isGeneratingPlan ?? this.isGeneratingPlan,
      isSendingMessage: isSendingMessage ?? this.isSendingMessage,
    );
  }
}

final planRepositoryProvider = Provider<PlanRepository>((ref) {
  return PlanRepository(localStore: ref.watch(localStoreServiceProvider));
});

final coachControllerProvider =
    NotifierProvider<CoachController, CoachState>(CoachController.new);

class CoachController extends Notifier<CoachState> {
  final _uuid = const Uuid();

  @override
  CoachState build() {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    if (user == null) {
      return const CoachState(isLoading: false);
    }

    unawaited(Future<void>.microtask(() => _loadUserData(user.uid)));
    return const CoachState(isLoading: true);
  }

  PlanRepository get _repo => ref.read(planRepositoryProvider);

  Future<void> _loadUserData(String uid) async {
    final profile = await _repo.loadProfile(uid);
    final plan = await _repo.loadActivePlan(uid);
    final messages = await _repo.loadMessages(uid);

    final seededMessages = messages.isNotEmpty
        ? messages
        : [
            CoachMessage(
              id: _uuid.v4(),
              role: 'assistant',
              content: profile == null
                  ? 'Welcome to InShape AI. Answer 4 quick steps and I will build your daily nutrition targets and 7-day training plan.'
                  : 'Ready to train, ${profile.displayName}. Ask me for meal ideas, form tips, warm-ups, or workout adjustments anytime.',
              createdAt: DateTime.now(),
            ),
          ];

    state = CoachState(
      profile: profile,
      activePlan: plan,
      messages: seededMessages,
      isLoading: false,
    );
  }

  Future<void> completeOnboarding({
    required FitnessGoal goal,
    required BiologicalSex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required WorkoutEnvironment environment,
    required int daysPerWeek,
  }) async {
    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    state = state.copyWith(isGeneratingPlan: true);

    final profile = FitnessProfile.fromInput(
      uid: user.uid,
      email: user.email,
      displayName: user.displayName,
      goal: goal,
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      environment: environment,
      daysPerWeek: daysPerWeek,
      onboardingCompleted: true,
    );

    final ai = ref.read(geminiAIServiceProvider);
    final plan = await ai.generateWorkoutPlan(profile);

    await _repo.saveProfile(profile);
    await _repo.saveActivePlan(user.uid, plan);

    final intro = CoachMessage(
      id: _uuid.v4(),
      role: 'assistant',
      content:
          'Plan locked in: ${plan.title}. Daily target: ${profile.dailyCalories} kcal (${profile.proteinGrams}g P / ${profile.carbsGrams}g C / ${profile.fatsGrams}g F). ${plan.coachSummary}',
      createdAt: DateTime.now(),
    );
    await _repo.appendMessage(user.uid, intro);

    state = state.copyWith(
      profile: profile,
      activePlan: plan,
      messages: [...state.messages, intro],
      isGeneratingPlan: false,
      isLoading: false,
    );
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final user = ref.read(authControllerProvider).user;
    if (user == null) return;

    final userMsg = CoachMessage(
      id: _uuid.v4(),
      role: 'user',
      content: trimmed,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isSendingMessage: true,
    );
    await _repo.appendMessage(user.uid, userMsg);

    final history = state.messages
        .map((m) => (role: m.role, content: m.content))
        .toList();

    final replyText = await ref.read(geminiAIServiceProvider).sendCoachMessage(
          userMessage: trimmed,
          profile: state.profile,
          activePlan: state.activePlan,
          history: history,
        );

    final aiMsg = CoachMessage(
      id: _uuid.v4(),
      role: 'assistant',
      content: replyText,
      createdAt: DateTime.now(),
    );
    await _repo.appendMessage(user.uid, aiMsg);

    state = state.copyWith(
      messages: [...state.messages, aiMsg],
      isSendingMessage: false,
    );
  }

  Future<void> adjustWorkoutIntensity({required bool lighter}) async {
    final plan = state.activePlan;
    final user = ref.read(authControllerProvider).user;
    if (plan == null || user == null) return;

    final adjustedDays = plan.days.map((day) {
      if (day.isRestDay) return day;
      final updatedExercises = day.exercises.map((ex) {
        final newSets = lighter
            ? (ex.sets - 1).clamp(2, 6)
            : (ex.sets + 1).clamp(2, 6);
        final newReps = lighter
            ? (ex.reps - 2).clamp(6, 50)
            : (ex.reps + 2).clamp(6, 50);
        return PlannedExercise(
          exerciseId: ex.exerciseId,
          name: ex.name,
          sets: newSets,
          reps: newReps,
          restSeconds: ex.restSeconds,
          primaryMuscles: ex.primaryMuscles,
          notes: ex.notes,
          supportsPoseTracking: ex.supportsPoseTracking,
        );
      }).toList();
      return WorkoutDay(
        dayNumber: day.dayNumber,
        dayName: day.dayName,
        focus: day.focus,
        isRestDay: day.isRestDay,
        estimatedMinutes: day.estimatedMinutes,
        exercises: updatedExercises,
      );
    }).toList();

    final updatedPlan = WorkoutPlan(
      id: plan.id,
      title: plan.title,
      goal: plan.goal,
      dailyCalories: plan.dailyCalories,
      proteinGrams: plan.proteinGrams,
      carbsGrams: plan.carbsGrams,
      fatsGrams: plan.fatsGrams,
      coachSummary: lighter
          ? 'Intensity dialled back for recovery (-1 set / -2 reps per movement).'
          : 'Progressive overload bumped (+1 set / +2 reps per movement).',
      days: adjustedDays,
      createdAt: plan.createdAt,
      updatedAt: DateTime.now(),
    );

    await _repo.saveActivePlan(user.uid, updatedPlan);
    final note = CoachMessage(
      id: _uuid.v4(),
      role: 'assistant',
      content: updatedPlan.coachSummary,
      createdAt: DateTime.now(),
    );
    await _repo.appendMessage(user.uid, note);

    state = state.copyWith(
      activePlan: updatedPlan,
      messages: [...state.messages, note],
    );
  }

  /// Updates the user's goal, weight, days/week, or gym gear and rebuilds their 7-day plan.
  Future<void> updateProfileAndRebuildPlan({
    required String displayName,
    required FitnessGoal goal,
    required double weightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required WorkoutEnvironment environment,
    required int daysPerWeek,
  }) async {
    final current = state.profile;
    final user = ref.read(authControllerProvider).user;
    if (current == null || user == null) return;

    state = state.copyWith(isGeneratingPlan: true);

    final updatedProfile = current.copyWith(
      displayName: displayName.trim().isEmpty ? current.displayName : displayName.trim(),
      goal: goal,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      environment: environment,
      daysPerWeek: daysPerWeek,
      onboardingCompleted: true,
    );

    final newPlan =
        await ref.read(geminiAIServiceProvider).generateWorkoutPlan(updatedProfile);
    await _repo.saveProfile(updatedProfile);
    await _repo.saveActivePlan(user.uid, newPlan);

    final note = CoachMessage(
      id: _uuid.v4(),
      role: 'assistant',
      content:
          'Updated your profile and rebuilt "${newPlan.title}" (${updatedProfile.dailyCalories} kcal/day, ${updatedProfile.proteinGrams}g protein).',
      createdAt: DateTime.now(),
    );
    await _repo.appendMessage(user.uid, note);

    state = state.copyWith(
      profile: updatedProfile,
      activePlan: newPlan,
      messages: [...state.messages, note],
      isGeneratingPlan: false,
    );
  }
}
