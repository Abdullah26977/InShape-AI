import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/core/services/gemini_ai_service.dart';
import 'package:inshape_ai/core/utils/metabolic_calculator.dart';
import 'package:inshape_ai/features/ai_coach/domain/fitness_profile.dart';

void main() {
  group('WorkoutPlan fallback generator', () {
    test('creates 7 days matching requested training frequency', () {
      final profile = FitnessProfile.fromInput(
        uid: 'u1',
        email: 'athlete@inshape.ai',
        displayName: 'Alex',
        goal: FitnessGoal.gainMuscle,
        sex: BiologicalSex.male,
        age: 23,
        heightCm: 178,
        weightKg: 72,
        targetWeightKg: 78,
        activityLevel: ActivityLevel.moderate,
        environment: WorkoutEnvironment.dumbbellsOnly,
        daysPerWeek: 4,
      );

      final plan = GeminiAIService.buildFallbackWorkoutPlan(profile);

      expect(plan.days.length, 7);
      expect(plan.activeTrainingWeekdays.length, 4);
      expect(plan.days.where((d) => d.isRestDay).length, 3);
      expect(plan.dailyCalories, profile.dailyCalories);
    });
  });
}
