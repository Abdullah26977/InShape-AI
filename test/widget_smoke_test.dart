import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:inshape_ai/core/theme/ai_brand_icons.dart';
import 'package:inshape_ai/core/theme/app_theme.dart';
import 'package:inshape_ai/features/ai_coach/domain/workout_plan.dart';
import 'package:inshape_ai/features/dashboard/presentation/dashboard_screen.dart';
import 'package:inshape_ai/features/nutrition/presentation/nutrition_screen.dart';
import 'package:inshape_ai/features/tools/presentation/fitness_tools_screen.dart';
import 'package:inshape_ai/features/workouts_3d/presentation/active_workout_screen.dart';
import 'package:inshape_ai/features/workouts_3d/presentation/exercise_detail_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Custom AI icons and FitnessToolsScreen render and switch tabs',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const FitnessToolsScreen(),
        ),
      ),
    );

    expect(find.text('Gym Tools & Calculators'), findsOneWidget);
    expect(find.text('Start Timer'), findsOneWidget);

    await tester.tap(find.text('1RM Strength'));
    await tester.pumpAndSettle();
    expect(find.text('ESTIMATED 1-REP MAX'), findsOneWidget);

    await tester.tap(find.text('Barbell Plates'));
    await tester.pumpAndSettle();
    expect(find.text('Load Each Side of the Bar'), findsOneWidget);

    await tester.tap(find.text('Body Fat %'));
    await tester.pumpAndSettle();
    expect(find.text('ESTIMATED BODY FAT'), findsOneWidget);
  });

  testWidgets('Brand emblems and ExerciseDetailScreen render cleanly',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const Column(
            children: [
              InShapeCrestLogo(size: 48),
              AnimatedAICoreIcon(size: 48),
              Expanded(child: ExerciseDetailScreen(exerciseId: 'squat')),
            ],
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Bodyweight / Goblet Squat'), findsOneWidget);
    expect(find.text('Animated Video'), findsOneWidget);
    expect(find.text('3D Muscle View'), findsOneWidget);
  });

  testWidgets('Dashboard, Nutrition, and ActiveWorkoutScreen render cleanly',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const DashboardScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('DAILY READINESS'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const NutritionScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Quick High-Protein Meals'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const ActiveWorkoutScreen(
            title: 'Upper Body Test',
            focus: 'Chest & Arms',
            exercises: [
              PlannedExercise(
                exerciseId: 'pushup',
                name: 'Strict Push-Up',
                sets: 3,
                reps: 12,
                restSeconds: 45,
                primaryMuscles: ['Chest'],
                notes: 'Keep core braced',
                supportsPoseTracking: true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Track Your Sets'), findsOneWidget);
  });
}
