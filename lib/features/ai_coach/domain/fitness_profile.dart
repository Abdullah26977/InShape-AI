import '../../../core/utils/metabolic_calculator.dart';

class FitnessProfile {
  const FitnessProfile({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.goal,
    required this.sex,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.environment,
    required this.daysPerWeek,
    required this.bmr,
    required this.tdee,
    required this.dailyCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.waterGoalMl,
    required this.onboardingCompleted,
    required this.updatedAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final FitnessGoal goal;
  final BiologicalSex sex;
  final int age;
  final double heightCm;
  final double weightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final WorkoutEnvironment environment;
  final int daysPerWeek;
  final double bmr;
  final double tdee;
  final int dailyCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatsGrams;
  final int waterGoalMl;
  final bool onboardingCompleted;
  final DateTime updatedAt;

  factory FitnessProfile.fromInput({
    required String uid,
    required String email,
    required String displayName,
    required FitnessGoal goal,
    required BiologicalSex sex,
    required int age,
    required double heightCm,
    required double weightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required WorkoutEnvironment environment,
    required int daysPerWeek,
    bool onboardingCompleted = true,
  }) {
    final targets = MetabolicCalculator.computeTargets(
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      goal: goal,
    );

    return FitnessProfile(
      uid: uid,
      email: email,
      displayName: displayName,
      goal: goal,
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      environment: environment,
      daysPerWeek: daysPerWeek.clamp(1, 7),
      bmr: targets.bmr,
      tdee: targets.tdee,
      dailyCalories: targets.dailyCalories,
      proteinGrams: targets.proteinGrams,
      carbsGrams: targets.carbsGrams,
      fatsGrams: targets.fatsGrams,
      waterGoalMl: targets.waterGoalMl,
      onboardingCompleted: onboardingCompleted,
      updatedAt: DateTime.now(),
    );
  }

  factory FitnessProfile.fromMap(Map<String, dynamic> map, {String? fallbackUid}) {
    return FitnessProfile(
      uid: (map['uid'] as String?) ?? fallbackUid ?? 'local_athlete',
      email: (map['email'] as String?) ?? '',
      displayName: (map['displayName'] as String?) ?? 'Athlete',
      goal: FitnessGoal.fromId(map['goal'] as String?),
      sex: BiologicalSex.fromId(map['gender'] as String?),
      age: (map['age'] as num?)?.toInt() ?? 24,
      heightCm: (map['heightCm'] as num?)?.toDouble() ?? 175,
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 74,
      targetWeightKg: (map['targetWeightKg'] as num?)?.toDouble() ?? 70,
      activityLevel: ActivityLevel.fromId(map['activityLevel'] as String?),
      environment: WorkoutEnvironment.fromId(map['environment'] as String?),
      daysPerWeek: ((map['daysPerWeek'] as num?)?.toInt() ?? 4).clamp(1, 7),
      bmr: (map['bmr'] as num?)?.toDouble() ?? 1700,
      tdee: (map['tdee'] as num?)?.toDouble() ?? 2450,
      dailyCalories: (map['dailyCalories'] as num?)?.toInt() ?? 2200,
      proteinGrams: (map['proteinGrams'] as num?)?.toInt() ?? 155,
      carbsGrams: (map['carbsGrams'] as num?)?.toInt() ?? 230,
      fatsGrams: (map['fatsGrams'] as num?)?.toInt() ?? 70,
      waterGoalMl: (map['waterGoalMl'] as num?)?.toInt() ?? 2600,
      onboardingCompleted: (map['onboardingCompleted'] as bool?) ?? false,
      updatedAt: DateTime.tryParse((map['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'goal': goal.id,
      'gender': sex.id,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'targetWeightKg': targetWeightKg,
      'activityLevel': activityLevel.id,
      'environment': environment.id,
      'daysPerWeek': daysPerWeek,
      'bmr': bmr,
      'tdee': tdee,
      'dailyCalories': dailyCalories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
      'waterGoalMl': waterGoalMl,
      'onboardingCompleted': onboardingCompleted,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  FitnessProfile copyWith({
    String? displayName,
    FitnessGoal? goal,
    double? weightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    WorkoutEnvironment? environment,
    int? daysPerWeek,
    bool? onboardingCompleted,
  }) {
    return FitnessProfile.fromInput(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      goal: goal ?? this.goal,
      sex: sex,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg ?? this.weightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      environment: environment ?? this.environment,
      daysPerWeek: daysPerWeek ?? this.daysPerWeek,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }
}
