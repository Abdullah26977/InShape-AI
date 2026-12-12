import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/core/utils/metabolic_calculator.dart';

void main() {
  group('MetabolicCalculator', () {
    test('computes Mifflin-St Jeor BMR accurately for male and female', () {
      final maleBmr = MetabolicCalculator.calculateBmr(
        sex: BiologicalSex.male,
        age: 25,
        heightCm: 180,
        weightKg: 80,
      );
      // 10*80 + 6.25*180 - 5*25 + 5 = 800 + 1125 - 125 + 5 = 1805
      expect(maleBmr, closeTo(1805.0, 0.01));

      final femaleBmr = MetabolicCalculator.calculateBmr(
        sex: BiologicalSex.female,
        age: 28,
        heightCm: 165,
        weightKg: 60,
      );
      // 10*60 + 6.25*165 - 5*28 - 161 = 600 + 1031.25 - 140 - 161 = 1330.25
      expect(femaleBmr, closeTo(1330.25, 0.01));
    });

    test('adjusts calories and macro calories consistently across goals', () {
      final cut = MetabolicCalculator.computeTargets(
        sex: BiologicalSex.male,
        age: 26,
        heightCm: 178,
        weightKg: 85,
        targetWeightKg: 75,
        activityLevel: ActivityLevel.moderate,
        goal: FitnessGoal.loseWeight,
      );
      final bulk = MetabolicCalculator.computeTargets(
        sex: BiologicalSex.male,
        age: 26,
        heightCm: 178,
        weightKg: 85,
        targetWeightKg: 90,
        activityLevel: ActivityLevel.moderate,
        goal: FitnessGoal.gainMuscle,
      );

      expect(cut.dailyCalories, lessThan(cut.tdee));
      expect(bulk.dailyCalories, greaterThan(bulk.tdee));
      expect(cut.waterGoalMl, greaterThanOrEqualTo(1800));
      expect(cut.proteinGrams, greaterThan(120));
    });
  });
}
