import '../../../core/utils/metabolic_calculator.dart';

class PlannedExercise {
  const PlannedExercise({
    required this.exerciseId,
    required this.name,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    required this.primaryMuscles,
    required this.notes,
    this.supportsPoseTracking = false,
  });

  final String exerciseId;
  final String name;
  final int sets;
  final int reps;
  final int restSeconds;
  final List<String> primaryMuscles;
  final String notes;
  final bool supportsPoseTracking;

  static const Set<String> trackedIds = {
    'squat',
    'pushup',
    'bicep_curl',
    'lunge',
    'shoulder_press',
    'deadlift',
  };

  factory PlannedExercise.fromMap(Map<String, dynamic> map) {
    final rawId = (map['exerciseId'] as String? ?? 'squat').toLowerCase().trim();
    final normalizedId = _normalizeId(rawId);
    final muscles = (map['primaryMuscles'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const ['Full Body'];

    return PlannedExercise(
      exerciseId: normalizedId,
      name: (map['name'] as String?) ?? 'Bodyweight Squat',
      sets: ((map['sets'] as num?)?.toInt() ?? 3).clamp(1, 10),
      reps: ((map['reps'] as num?)?.toInt() ?? 12).clamp(1, 100),
      restSeconds: ((map['restSeconds'] as num?)?.toInt() ?? 60).clamp(15, 300),
      primaryMuscles: muscles,
      notes: (map['notes'] as String?) ?? 'Smooth pace and full range of motion.',
      supportsPoseTracking:
          (map['supportsPoseTracking'] as bool?) ?? trackedIds.contains(normalizedId),
    );
  }

  static String _normalizeId(String id) {
    if (id.contains('squat')) return 'squat';
    if (id.contains('push')) return 'pushup';
    if (id.contains('curl')) return 'bicep_curl';
    if (id.contains('lunge')) return 'lunge';
    if (id.contains('shoulder') || id == 'press') return 'shoulder_press';
    if (id.contains('bench') || id.contains('chest_press')) return 'bench_press';
    if (id.contains('deadlift') || id.contains('rdl')) return 'deadlift';
    if (id.contains('pullup') || id.contains('chin')) return 'pullup';
    if (id.contains('row')) return 'dumbbell_row';
    if (id.contains('bridge') || id.contains('thrust')) return 'glute_bridge';
    if (id.contains('twist')) return 'russian_twist';
    if (id.contains('plank')) return 'plank';
    return id;
  }

  Map<String, dynamic> toMap() {
    return {
      'exerciseId': exerciseId,
      'name': name,
      'sets': sets,
      'reps': reps,
      'restSeconds': restSeconds,
      'primaryMuscles': primaryMuscles,
      'notes': notes,
      'supportsPoseTracking': supportsPoseTracking,
    };
  }
}

class WorkoutDay {
  const WorkoutDay({
    required this.dayNumber,
    required this.dayName,
    required this.focus,
    required this.isRestDay,
    required this.estimatedMinutes,
    required this.exercises,
  });

  final int dayNumber;
  final String dayName;
  final String focus;
  final bool isRestDay;
  final int estimatedMinutes;
  final List<PlannedExercise> exercises;

  factory WorkoutDay.fromMap(Map<String, dynamic> map) {
    final rawExercises = map['exercises'] as List<dynamic>? ?? const [];
    final exercises = rawExercises
        .whereType<Map<dynamic, dynamic>>()
        .map((e) => PlannedExercise.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return WorkoutDay(
      dayNumber: ((map['dayNumber'] as num?)?.toInt() ?? 1).clamp(1, 7),
      dayName: (map['dayName'] as String?) ?? 'Monday',
      focus: (map['focus'] as String?) ?? 'Full Body Strength',
      isRestDay: (map['isRestDay'] as bool?) ?? exercises.isEmpty,
      estimatedMinutes: ((map['estimatedMinutes'] as num?)?.toInt() ?? 40).clamp(0, 180),
      exercises: exercises,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dayNumber': dayNumber,
      'dayName': dayName,
      'focus': focus,
      'isRestDay': isRestDay,
      'estimatedMinutes': estimatedMinutes,
      'exercises': exercises.map((e) => e.toMap()).toList(),
    };
  }
}

class WorkoutPlan {
  const WorkoutPlan({
    required this.id,
    required this.title,
    required this.goal,
    required this.dailyCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatsGrams,
    required this.coachSummary,
    required this.days,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final FitnessGoal goal;
  final int dailyCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatsGrams;
  final String coachSummary;
  final List<WorkoutDay> days;
  final DateTime createdAt;
  final DateTime updatedAt;

  WorkoutDay dayForWeekday(int weekday) {
    return days.firstWhere(
      (d) => d.dayNumber == weekday,
      orElse: () => days.first,
    );
  }

  List<int> get activeTrainingWeekdays =>
      days.where((d) => !d.isRestDay).map((d) => d.dayNumber).toList();

  factory WorkoutPlan.fromMap(Map<String, dynamic> map, {String id = 'active_plan'}) {
    final rawDays = map['days'] as List<dynamic>? ?? const [];
    final days = rawDays
        .whereType<Map<dynamic, dynamic>>()
        .map((d) => WorkoutDay.fromMap(Map<String, dynamic>.from(d)))
        .toList();

    return WorkoutPlan(
      id: id,
      title: (map['title'] as String?) ?? 'InShape AI Custom Split',
      goal: FitnessGoal.fromId(map['goal'] as String?),
      dailyCalories: (map['dailyCalories'] as num?)?.toInt() ?? 2200,
      proteinGrams: (map['proteinGrams'] as num?)?.toInt() ?? 155,
      carbsGrams: (map['carbsGrams'] as num?)?.toInt() ?? 230,
      fatsGrams: (map['fatsGrams'] as num?)?.toInt() ?? 70,
      coachSummary: (map['coachSummary'] as String?) ??
          'Balanced progressive overload paired with protein-forward recovery.',
      days: days,
      createdAt: DateTime.tryParse((map['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse((map['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'goal': goal.id,
      'dailyCalories': dailyCalories,
      'proteinGrams': proteinGrams,
      'carbsGrams': carbsGrams,
      'fatsGrams': fatsGrams,
      'coachSummary': coachSummary,
      'days': days.map((d) => d.toMap()).toList(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}
