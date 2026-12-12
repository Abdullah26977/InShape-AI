enum FitnessGoal {
  loseWeight('lose_weight', 'Lose Weight'),
  gainMuscle('gain_muscle', 'Gain Muscle'),
  recomposition('recomposition', 'Body Recomposition');

  const FitnessGoal(this.id, this.label);
  final String id;
  final String label;

  static FitnessGoal fromId(String? value) {
    return FitnessGoal.values.firstWhere(
      (g) => g.id == value,
      orElse: () => FitnessGoal.recomposition,
    );
  }
}

enum BiologicalSex {
  male('male', 'Male'),
  female('female', 'Female'),
  other('other', 'Prefer not to say');

  const BiologicalSex(this.id, this.label);
  final String id;
  final String label;

  static BiologicalSex fromId(String? value) {
    return BiologicalSex.values.firstWhere(
      (s) => s.id == value,
      orElse: () => BiologicalSex.male,
    );
  }
}

enum ActivityLevel {
  sedentary('sedentary', 'Sedentary (desk job, little exercise)', 1.2),
  light('light', 'Lightly Active (1-2 days/wk)', 1.375),
  moderate('moderate', 'Moderately Active (3-4 days/wk)', 1.55),
  active('active', 'Very Active (5-6 days/wk)', 1.725),
  athlete('athlete', 'Athlete (intense daily training)', 1.9);

  const ActivityLevel(this.id, this.label, this.multiplier);
  final String id;
  final String label;
  final double multiplier;

  static ActivityLevel fromId(String? value) {
    return ActivityLevel.values.firstWhere(
      (a) => a.id == value,
      orElse: () => ActivityLevel.moderate,
    );
  }
}

enum WorkoutEnvironment {
  homeBodyweight('home_bodyweight', 'Home / Bodyweight'),
  dumbbellsOnly('dumbbells_only', 'Dumbbells Only'),
  fullGym('full_gym', 'Full Gym');

  const WorkoutEnvironment(this.id, this.label);
  final String id;
  final String label;

  static WorkoutEnvironment fromId(String? value) {
    return WorkoutEnvironment.values.firstWhere(
      (e) => e.id == value,
      orElse: () => WorkoutEnvironment.homeBodyweight,
    );
  }
}

class MetabolicTargets {
  const MetabolicTargets({
    required this.bmr,
    required this.tdee,
    required this.dailyCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.waterGoalMl,
  });

  final double bmr;
  final double tdee;
  final int dailyCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatsGrams;
  final int waterGoalMl;
}

/// Computes BMR (Mifflin-St Jeor), TDEE, daily calorie target, macro targets, and hydration goal.
abstract final class MetabolicCalculator {
  static double calculateBmr({
    required BiologicalSex sex,
    required int age,
    required double heightCm,
    required double weightKg,
  }) {
    final sexConstant = switch (sex) {
      BiologicalSex.male => 5.0,
      BiologicalSex.female => -161.0,
      BiologicalSex.other => -78.0,
    };

    return (10.0 * weightKg) + (6.25 * heightCm) - (5.0 * age) + sexConstant;
  }

  static MetabolicTargets computeTargets({
    required BiologicalSex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required FitnessGoal goal,
  }) {
    final bmr = calculateBmr(
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
    );
    final tdee = bmr * activityLevel.multiplier;

    final int dailyCalories;
    final double proteinPerKg;
    final double fatCalorieRatio;

    switch (goal) {
      case FitnessGoal.loseWeight:
        final minimumSafeCalories = sex == BiologicalSex.male ? 1500 : 1200;
        dailyCalories = (tdee - 450).round().clamp(minimumSafeCalories, 5000);
        proteinPerKg = 2.0;
        fatCalorieRatio = 0.28;
      case FitnessGoal.gainMuscle:
        dailyCalories = (tdee + 300).round().clamp(1400, 6000);
        proteinPerKg = 2.0;
        fatCalorieRatio = 0.25;
      case FitnessGoal.recomposition:
        dailyCalories = (tdee - 100).round().clamp(1200, 5500);
        proteinPerKg = 2.1;
        fatCalorieRatio = 0.26;
    }

    // Anchor protein on effective lean reference when user targets large weight loss.
    final referenceWeight = goal == FitnessGoal.loseWeight && targetWeightKg < weightKg
        ? (weightKg + targetWeightKg) / 2.0
        : weightKg;

    final maxProteinGrams = ((dailyCalories * 0.42) / 4.0).floor();
    final proteinGrams = (referenceWeight * proteinPerKg)
        .round()
        .clamp(60, maxProteinGrams > 60 ? maxProteinGrams : 60);

    final fatsGrams = ((dailyCalories * fatCalorieRatio) / 9.0).round().clamp(35, 180);
    final remainingCalories =
        dailyCalories - (proteinGrams * 4) - (fatsGrams * 9);
    final carbsGrams = remainingCalories > 0 ? (remainingCalories / 4.0).round() : 20;

    final waterGoalMl = (weightKg * 35.0).round().clamp(1800, 4500);

    return MetabolicTargets(
      bmr: double.parse(bmr.toStringAsFixed(1)),
      tdee: double.parse(tdee.toStringAsFixed(1)),
      dailyCalories: dailyCalories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatsGrams: fatsGrams,
      waterGoalMl: waterGoalMl,
    );
  }
}
