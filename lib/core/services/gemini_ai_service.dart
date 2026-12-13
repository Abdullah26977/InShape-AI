import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import '../../features/ai_coach/domain/fitness_profile.dart';
import '../../features/ai_coach/domain/workout_plan.dart';
import '../../features/nutrition/domain/meal_models.dart';
import '../constants/app_config.dart';
import '../utils/metabolic_calculator.dart';

class GeminiAIService {
  GeminiAIService();

  static final Schema _workoutPlanSchema = Schema.object(
    description: '7-day personalized workout plan.',
    properties: {
      'title': Schema.string(description: 'Concise split title'),
      'coachSummary': Schema.string(
        description: 'Actionable 2-sentence overview from the AI coach.',
      ),
      'days': Schema.array(
        description: 'Exactly 7 entries from Monday (1) to Sunday (7).',
        items: Schema.object(
          properties: {
            'dayNumber': Schema.integer(description: '1 for Monday .. 7 for Sunday'),
            'dayName': Schema.string(description: 'Day name e.g. Monday'),
            'focus': Schema.string(description: 'Muscle group or Recovery focus'),
            'isRestDay': Schema.boolean(),
            'estimatedMinutes': Schema.integer(),
            'exercises': Schema.array(
              items: Schema.object(
                properties: {
                  'exerciseId': Schema.enumString(
                    enumValues: [
                      'squat',
                      'pushup',
                      'bicep_curl',
                      'lunge',
                      'shoulder_press',
                      'dumbbell_row',
                      'plank',
                      'deadlift',
                      'bench_press',
                      'pullup',
                      'glute_bridge',
                      'russian_twist',
                    ],
                  ),
                  'name': Schema.string(),
                  'sets': Schema.integer(),
                  'reps': Schema.integer(),
                  'restSeconds': Schema.integer(),
                  'primaryMuscles': Schema.array(items: Schema.string()),
                  'notes': Schema.string(),
                },
                requiredProperties: [
                  'exerciseId',
                  'name',
                  'sets',
                  'reps',
                  'restSeconds',
                  'primaryMuscles',
                  'notes',
                ],
              ),
            ),
          },
          requiredProperties: [
            'dayNumber',
            'dayName',
            'focus',
            'isRestDay',
            'estimatedMinutes',
            'exercises',
          ],
        ),
      ),
    },
    requiredProperties: ['title', 'coachSummary', 'days'],
  );

  static final Schema _mealVisionSchema = Schema.object(
    description: 'Structured nutrition breakdown from a meal photograph.',
    properties: {
      'mealName': Schema.string(description: 'Concise name of the meal'),
      'items': Schema.array(
        items: Schema.object(
          properties: {
            'name': Schema.string(),
            'estimatedGrams': Schema.number(),
            'calories': Schema.integer(),
            'proteinGrams': Schema.number(),
            'carbsGrams': Schema.number(),
            'fatsGrams': Schema.number(),
          },
          requiredProperties: [
            'name',
            'estimatedGrams',
            'calories',
            'proteinGrams',
            'carbsGrams',
            'fatsGrams',
          ],
        ),
      ),
      'totalCalories': Schema.integer(),
      'totalProteinGrams': Schema.number(),
      'totalCarbsGrams': Schema.number(),
      'totalFatsGrams': Schema.number(),
      'healthScore': Schema.integer(description: 'Score from 1 to 100'),
      'coachTip': Schema.string(
        description: 'Short, practical nutrition tip from the AI coach.',
      ),
    },
    requiredProperties: [
      'mealName',
      'items',
      'totalCalories',
      'totalProteinGrams',
      'totalCarbsGrams',
      'totalFatsGrams',
      'healthScore',
      'coachTip',
    ],
  );

  Future<WorkoutPlan> generateWorkoutPlan(FitnessProfile profile) async {
    if (!AppConfig.hasGeminiApiKey) {
      return buildFallbackWorkoutPlan(profile);
    }

    try {
      final model = GenerativeModel(
        model: AppConfig.geminiModelName,
        apiKey: AppConfig.geminiApiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: _workoutPlanSchema,
          temperature: 0.3,
        ),
      );

      final prompt = '''
Create a 7-day personalized workout split for an athlete with:
- Goal: ${profile.goal.label}
- Sex: ${profile.sex.label}, Age: ${profile.age}, Height: ${profile.heightCm} cm, Weight: ${profile.weightKg} kg, Target Weight: ${profile.targetWeightKg} kg
- Activity Level: ${profile.activityLevel.label}
- Environment: ${profile.environment.label}
- Training Days Per Week: ${profile.daysPerWeek}
- Daily Calories: ${profile.dailyCalories} kcal (P ${profile.proteinGrams}g / C ${profile.carbsGrams}g / F ${profile.fatsGrams}g)

Ensure exactly 7 days (dayNumber 1..7) where exactly ${profile.daysPerWeek} days are active training days and ${7 - profile.daysPerWeek} days are rest/recovery days (isRestDay: true, exercises: []).
Prioritize the supported exercises (squat, pushup, bicep_curl, lunge, shoulder_press, dumbbell_row, plank, deadlift, bench_press, pullup, glute_bridge, russian_twist) adapted to ${profile.environment.label}. Use clear, encouraging, everyday English.
''';

      final response = await model.generateContent([Content.text(prompt)]);
      final rawText = response.text;
      if (rawText == null || rawText.trim().isEmpty) {
        return buildFallbackWorkoutPlan(profile);
      }

      final parsed = jsonDecode(rawText) as Map<String, dynamic>;
      final now = DateTime.now();
      return WorkoutPlan.fromMap({
        ...parsed,
        'goal': profile.goal.id,
        'dailyCalories': profile.dailyCalories,
        'proteinGrams': profile.proteinGrams,
        'carbsGrams': profile.carbsGrams,
        'fatsGrams': profile.fatsGrams,
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
      });
    } catch (error) {
      debugPrint('Gemini plan generation fallback triggered: $error');
      return buildFallbackWorkoutPlan(profile);
    }
  }

  Future<MealAnalysisDraft> analyzeMealImage({
    required Uint8List imageBytes,
    String mimeType = 'image/jpeg',
    String? mealHint,
  }) async {
    if (!AppConfig.hasGeminiApiKey) {
      return _offlineMealEstimate(mealHint: mealHint);
    }

    try {
      final model = GenerativeModel(
        model: AppConfig.geminiModelName,
        apiKey: AppConfig.geminiApiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          responseSchema: _mealVisionSchema,
          temperature: 0.2,
        ),
      );

      final prompt = '''
Analyze this meal photo carefully. Identify every visible food item, estimate realistic portion weights in grams, compute calories and macronutrients (protein, carbs, fats in grams), assign a 1-100 health score, and give a concise coaching tip.
${mealHint != null && mealHint.trim().isNotEmpty ? 'User note: $mealHint' : ''}
''';

      final response = await model.generateContent([
        Content.multi([
          TextPart(prompt),
          DataPart(mimeType, imageBytes),
        ]),
      ]);

      final rawText = response.text;
      if (rawText == null || rawText.trim().isEmpty) {
        return _offlineMealEstimate(mealHint: mealHint);
      }

      final parsed = jsonDecode(rawText) as Map<String, dynamic>;
      return MealAnalysisDraft.fromJsonMap(parsed);
    } catch (error) {
      debugPrint('Gemini meal vision fallback triggered: $error');
      return _offlineMealEstimate(mealHint: mealHint);
    }
  }

  Future<String> sendCoachMessage({
    required String userMessage,
    FitnessProfile? profile,
    WorkoutPlan? activePlan,
    List<({String role, String content})> history = const [],
  }) async {
    if (!AppConfig.hasGeminiApiKey) {
      return _offlineCoachReply(
        userMessage: userMessage,
        profile: profile,
        activePlan: activePlan,
      );
    }

    try {
      final contextBlock = profile == null
          ? 'No user profile loaded yet.'
          : 'Athlete Profile: Goal=${profile.goal.label}, Weight=${profile.weightKg}kg, Target=${profile.targetWeightKg}kg, Calories=${profile.dailyCalories}kcal (P:${profile.proteinGrams}g C:${profile.carbsGrams}g F:${profile.fatsGrams}g), Env=${profile.environment.label}, Split=${activePlan?.title ?? "Pending"}.';

      final model = GenerativeModel(
        model: AppConfig.geminiModelName,
        apiKey: AppConfig.geminiApiKey,
        systemInstruction: Content.system(
          'You are InShape AI, an elite strength & nutrition coach. Give crisp, evidence-based, motivating guidance under 120 words. $contextBlock',
        ),
      );

      final contents = <Content>[
        for (final msg in history.take(8))
          Content(
            msg.role == 'user' ? 'user' : 'model',
            [TextPart(msg.content)],
          ),
        Content.text(userMessage),
      ];

      final response = await model.generateContent(contents);
      final reply = response.text?.trim();
      if (reply != null && reply.isNotEmpty) {
        return reply;
      }
    } catch (error) {
      debugPrint('Gemini coach chat fallback triggered: $error');
    }

    return _offlineCoachReply(
      userMessage: userMessage,
      profile: profile,
      activePlan: activePlan,
    );
  }

  /// Deterministic, science-backed 7-day plan fallback when running offline or without an API key.
  static WorkoutPlan buildFallbackWorkoutPlan(FitnessProfile profile) {
    final now = DateTime.now();
    const dayNames = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    final trainingDays = _pickTrainingDayIndices(profile.daysPerWeek);
    final isBodyweight =
        profile.environment == WorkoutEnvironment.homeBodyweight;

    final days = <WorkoutDay>[];
    var templateCycle = 0;

    for (var i = 0; i < 7; i++) {
      final dayNumber = i + 1;
      if (!trainingDays.contains(dayNumber)) {
        days.add(
          WorkoutDay(
            dayNumber: dayNumber,
            dayName: dayNames[i],
            focus: 'Active Recovery & Mobility',
            isRestDay: true,
            estimatedMinutes: 0,
            exercises: const [],
          ),
        );
        continue;
      }

      final block = templateCycle % 3;
      templateCycle++;

      if (block == 0) {
        days.add(
          WorkoutDay(
            dayNumber: dayNumber,
            dayName: dayNames[i],
            focus: 'Lower Body Power & Core',
            isRestDay: false,
            estimatedMinutes: 42,
            exercises: [
              PlannedExercise(
                exerciseId: 'squat',
                name: isBodyweight ? 'Bodyweight Squat' : 'Goblet Squat',
                sets: 4,
                reps: profile.goal == FitnessGoal.gainMuscle ? 10 : 14,
                restSeconds: 75,
                primaryMuscles: const ['Quads', 'Glutes', 'Core'],
                notes: 'Lower down until thighs are parallel and keep chest tall.',
                supportsPoseTracking: true,
              ),
              PlannedExercise(
                exerciseId: isBodyweight ? 'glute_bridge' : 'deadlift',
                name: isBodyweight
                    ? 'Glute Bridge'
                    : 'Romanian Dumbbell Deadlift',
                sets: 3,
                reps: 12,
                restSeconds: 75,
                primaryMuscles: const ['Hamstrings', 'Glutes'],
                notes: 'Push hips back with a flat spine and squeeze at the top.',
                supportsPoseTracking: !isBodyweight,
              ),
              PlannedExercise(
                exerciseId: 'lunge',
                name: isBodyweight ? 'Alternating Lunge' : 'Dumbbell Lunge',
                sets: 3,
                reps: 12,
                restSeconds: 60,
                primaryMuscles: const ['Glutes', 'Quads'],
                notes: 'Keep front knee steady and step back smoothly.',
                supportsPoseTracking: true,
              ),
              const PlannedExercise(
                exerciseId: 'plank',
                name: 'Forearm Plank Hold',
                sets: 3,
                reps: 45,
                restSeconds: 45,
                primaryMuscles: ['Core', 'Abs'],
                notes: 'Hold 45 seconds per set with tight abs and steady breathing.',
                supportsPoseTracking: false,
              ),
            ],
          ),
        );
      } else if (block == 1) {
        days.add(
          WorkoutDay(
            dayNumber: dayNumber,
            dayName: dayNames[i],
            focus: 'Chest, Shoulders & Core',
            isRestDay: false,
            estimatedMinutes: 40,
            exercises: [
              PlannedExercise(
                exerciseId: isBodyweight ? 'pushup' : 'bench_press',
                name: isBodyweight ? 'Strict Push-Up' : 'Dumbbell Chest Press',
                sets: 4,
                reps: 12,
                restSeconds: 60,
                primaryMuscles: const ['Chest', 'Front Shoulders', 'Triceps'],
                notes: 'Keep elbows tucked at 45 degrees and control the press.',
                supportsPoseTracking: isBodyweight,
              ),
              PlannedExercise(
                exerciseId: 'shoulder_press',
                name: isBodyweight
                    ? 'Pike Shoulder Press'
                    : 'Overhead Shoulder Press',
                sets: 3,
                reps: 10,
                restSeconds: 75,
                primaryMuscles: const ['Shoulders', 'Triceps'],
                notes: 'Keep abs tight and press cleanly overhead.',
                supportsPoseTracking: true,
              ),
              if (!isBodyweight)
                const PlannedExercise(
                  exerciseId: 'pushup',
                  name: 'Strict Push-Up Finisher',
                  sets: 3,
                  reps: 12,
                  restSeconds: 60,
                  primaryMuscles: ['Chest', 'Triceps'],
                  notes: 'Keep body straight like a plank on every rep.',
                  supportsPoseTracking: true,
                ),
              const PlannedExercise(
                exerciseId: 'russian_twist',
                name: 'Seated Russian Twist',
                sets: 3,
                reps: 20,
                restSeconds: 45,
                primaryMuscles: ['Obliques', 'Abs'],
                notes: 'Rotate shoulders smoothly from side to side.',
                supportsPoseTracking: false,
              ),
            ],
          ),
        );
      } else {
        days.add(
          WorkoutDay(
            dayNumber: dayNumber,
            dayName: dayNames[i],
            focus: 'Back, Biceps & Conditioning',
            isRestDay: false,
            estimatedMinutes: 40,
            exercises: [
              PlannedExercise(
                exerciseId: isBodyweight ? 'pullup' : 'dumbbell_row',
                name: isBodyweight
                    ? 'Pull-Up / Chin-Up'
                    : 'Single-Arm Dumbbell Row',
                sets: 4,
                reps: isBodyweight ? 8 : 12,
                restSeconds: 75,
                primaryMuscles: const ['Lats', 'Upper Back'],
                notes: 'Drive elbows back toward your ribs and squeeze at top.',
                supportsPoseTracking: false,
              ),
              PlannedExercise(
                exerciseId: 'bicep_curl',
                name: isBodyweight
                    ? 'Isometric Towel Curl'
                    : 'Strict Dumbbell Curl',
                sets: 3,
                reps: 12,
                restSeconds: 50,
                primaryMuscles: const ['Biceps', 'Forearms'],
                notes: 'Pin elbows to your sides and avoid swinging your back.',
                supportsPoseTracking: true,
              ),
              const PlannedExercise(
                exerciseId: 'squat',
                name: 'Tempo Squat Finisher',
                sets: 3,
                reps: 15,
                restSeconds: 60,
                primaryMuscles: ['Quads', 'Glutes'],
                notes: 'Take 3 full seconds to lower down on every rep.',
                supportsPoseTracking: true,
              ),
            ],
          ),
        );
      }
    }

    return WorkoutPlan(
      id: 'active_plan',
      title: '${profile.goal.label} • ${profile.daysPerWeek}-Day Plan',
      goal: profile.goal,
      dailyCalories: profile.dailyCalories,
      proteinGrams: profile.proteinGrams,
      carbsGrams: profile.carbsGrams,
      fatsGrams: profile.fatsGrams,
      coachSummary:
          'Built for ${profile.dailyCalories} kcal/day with ${profile.proteinGrams}g protein across ${profile.daysPerWeek} ${profile.environment.label.toLowerCase()} workouts per week.',
      days: days,
      createdAt: now,
      updatedAt: now,
    );
  }

  static Set<int> _pickTrainingDayIndices(int daysPerWeek) {
    return switch (daysPerWeek.clamp(1, 7)) {
      1 => {1},
      2 => {1, 4},
      3 => {1, 3, 5},
      4 => {1, 2, 4, 5},
      5 => {1, 2, 3, 5, 6},
      6 => {1, 2, 3, 4, 5, 6},
      _ => {1, 2, 3, 4, 5, 6, 7},
    };
  }

  MealAnalysisDraft _offlineMealEstimate({String? mealHint}) {
    final hint = mealHint?.trim();
    final title = (hint != null && hint.isNotEmpty)
        ? hint
        : 'Grilled Chicken & Rice Bowl';
    return MealAnalysisDraft(
      mealName: title,
      items: const [
        MealFoodItem(
          name: 'Lean Grilled Protein',
          estimatedGrams: 165,
          calories: 270,
          proteinGrams: 41,
          carbsGrams: 0,
          fatsGrams: 8,
        ),
        MealFoodItem(
          name: 'Steamed Jasmine Rice',
          estimatedGrams: 170,
          calories: 220,
          proteinGrams: 4.5,
          carbsGrams: 48,
          fatsGrams: 0.5,
        ),
        MealFoodItem(
          name: 'Roasted Broccoli & Olive Oil',
          estimatedGrams: 110,
          calories: 85,
          proteinGrams: 3,
          carbsGrams: 7,
          fatsGrams: 5,
        ),
      ],
      baseCalories: 575,
      baseProteinGrams: 48.5,
      baseCarbsGrams: 55,
      baseFatsGrams: 13.5,
      healthScore: 88,
      coachTip:
          'Add GEMINI_API_KEY via --dart-define for live multimodal dish recognition. Adjust portion slider if needed.',
      isFromOfflineFallback: true,
    );
  }

  String _offlineCoachReply({
    required String userMessage,
    FitnessProfile? profile,
    WorkoutPlan? activePlan,
  }) {
    final lower = userMessage.toLowerCase();
    if (lower.contains('meal') ||
        lower.contains('swap') ||
        lower.contains('protein') ||
        lower.contains('eat')) {
      final protein = profile?.proteinGrams ?? 150;
      return 'Aim for around $protein g protein today. Simple high-protein picks: 180g grilled chicken with jasmine rice, 3 whole eggs + 200g steak, or 200g Greek yogurt with a scoop of whey and berries.';
    }
    if (lower.contains('warm') || lower.contains('stretch')) {
      return 'Quick 5-minute warm-up: 30s arm circles, 10 bodyweight squats, 10 inchworms, and 2 light warm-up sets before your main working weight.';
    }
    if (lower.contains('recover') || lower.contains('sore') || lower.contains('rest')) {
      return 'Prioritize 7 to 8 hours of sleep, hit your daily water goal, take a brisk 15-minute walk to flush soreness, and keep protein steady even on rest days.';
    }
    if (lower.contains('squat') ||
        lower.contains('form') ||
        lower.contains('knee') ||
        lower.contains('push')) {
      return 'Keep your chest proud, tighten your core, and lower smoothly for 2-3 seconds on each rep. Open the AI Camera Coach for live angle checks and voice feedback.';
    }
    if (lower.contains('intensity') ||
        lower.contains('hard') ||
        lower.contains('tired') ||
        lower.contains('adjust')) {
      return 'To adjust today\'s workload without losing progress, keep the same exercises in ${activePlan?.title ?? "your plan"}, drop 1 set per movement, and stop 2 reps before failure.';
    }
    return 'Stay locked onto ${profile?.dailyCalories ?? 2200} kcal/day and today\'s ${activePlan?.title ?? "workout"} plan. Ask me about meals, form tips, warm-ups, or recovery anytime.';
  }
}
