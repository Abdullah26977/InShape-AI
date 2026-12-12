import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/features/nutrition/domain/meal_models.dart';

void main() {
  group('MealAnalysisDraft', () {
    test('parses JSON response and scales calories/macros by portion multiplier', () {
      final draft = MealAnalysisDraft.fromJsonMap({
        'mealName': 'Salmon Rice Bowl',
        'items': [
          {
            'name': 'Grilled Salmon',
            'estimatedGrams': 150,
            'calories': 300,
            'proteinGrams': 34,
            'carbsGrams': 0,
            'fatsGrams': 18,
          },
          {
            'name': 'Brown Rice',
            'estimatedGrams': 150,
            'calories': 180,
            'proteinGrams': 4,
            'carbsGrams': 38,
            'fatsGrams': 1.5,
          },
        ],
        'totalCalories': 480,
        'totalProteinGrams': 38,
        'totalCarbsGrams': 38,
        'totalFatsGrams': 19.5,
        'healthScore': 91,
        'coachTip': 'Great omega-3 and protein density.',
      });

      expect(draft.scaledCalories, 480);
      expect(draft.scaledTotalGrams, closeTo(300, 0.01));

      final doubled = draft.copyWith(portionMultiplier: 1.5);
      expect(doubled.scaledCalories, 720);
      expect(doubled.scaledProtein, closeTo(57.0, 0.01));
      expect(doubled.scaledTotalGrams, closeTo(450, 0.01));
    });
  });
}
