class CompletedWorkoutLog {
  const CompletedWorkoutLog({
    required this.id,
    required this.title,
    required this.focus,
    required this.durationSeconds,
    required this.totalSets,
    required this.totalReps,
    required this.totalVolumeKg,
    required this.caloriesBurned,
    required this.exerciseIds,
    required this.completedAt,
  });

  final String id;
  final String title;
  final String focus;
  final int durationSeconds;
  final int totalSets;
  final int totalReps;
  final double totalVolumeKg;
  final double caloriesBurned;
  final List<String> exerciseIds;
  final DateTime completedAt;

  factory CompletedWorkoutLog.fromMap(Map<String, dynamic> map) {
    return CompletedWorkoutLog(
      id: (map['id'] as String?) ?? '',
      title: (map['title'] as String?) ?? 'Training Session',
      focus: (map['focus'] as String?) ?? 'Full Body',
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      totalSets: (map['totalSets'] as num?)?.toInt() ?? 0,
      totalReps: (map['totalReps'] as num?)?.toInt() ?? 0,
      totalVolumeKg: (map['totalVolumeKg'] as num?)?.toDouble() ?? 0,
      caloriesBurned: (map['caloriesBurned'] as num?)?.toDouble() ?? 0,
      exerciseIds: (map['exerciseIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      completedAt: DateTime.tryParse((map['completedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'focus': focus,
      'durationSeconds': durationSeconds,
      'totalSets': totalSets,
      'totalReps': totalReps,
      'totalVolumeKg': totalVolumeKg,
      'caloriesBurned': caloriesBurned,
      'exerciseIds': exerciseIds,
      'completedAt': completedAt.toIso8601String(),
    };
  }
}

class BodyMeasurementLog {
  const BodyMeasurementLog({
    required this.id,
    required this.weightKg,
    this.bodyFatPercent,
    this.waistCm,
    this.chestCm,
    this.armCm,
    required this.loggedAt,
  });

  final String id;
  final double weightKg;
  final double? bodyFatPercent;
  final double? waistCm;
  final double? chestCm;
  final double? armCm;
  final DateTime loggedAt;

  factory BodyMeasurementLog.fromMap(Map<String, dynamic> map) {
    return BodyMeasurementLog(
      id: (map['id'] as String?) ?? '',
      weightKg: (map['weightKg'] as num?)?.toDouble() ?? 70,
      bodyFatPercent: (map['bodyFatPercent'] as num?)?.toDouble(),
      waistCm: (map['waistCm'] as num?)?.toDouble(),
      chestCm: (map['chestCm'] as num?)?.toDouble(),
      armCm: (map['armCm'] as num?)?.toDouble(),
      loggedAt: DateTime.tryParse((map['loggedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'weightKg': weightKg,
      'bodyFatPercent': bodyFatPercent,
      'waistCm': waistCm,
      'chestCm': chestCm,
      'armCm': armCm,
      'loggedAt': loggedAt.toIso8601String(),
    };
  }
}

class DailyHabitStatus {
  const DailyHabitStatus({
    required this.dateKey,
    this.creatineDone = false,
    this.stepsDone = false,
    this.sleepDone = false,
    this.mobilityDone = false,
  });

  final String dateKey;
  final bool creatineDone;
  final bool stepsDone;
  final bool sleepDone;
  final bool mobilityDone;

  int get completedCount =>
      (creatineDone ? 1 : 0) +
      (stepsDone ? 1 : 0) +
      (sleepDone ? 1 : 0) +
      (mobilityDone ? 1 : 0);

  DailyHabitStatus copyWith({
    bool? creatineDone,
    bool? stepsDone,
    bool? sleepDone,
    bool? mobilityDone,
  }) {
    return DailyHabitStatus(
      dateKey: dateKey,
      creatineDone: creatineDone ?? this.creatineDone,
      stepsDone: stepsDone ?? this.stepsDone,
      sleepDone: sleepDone ?? this.sleepDone,
      mobilityDone: mobilityDone ?? this.mobilityDone,
    );
  }

  factory DailyHabitStatus.fromMap(Map<String, dynamic> map) {
    return DailyHabitStatus(
      dateKey: (map['dateKey'] as String?) ?? '',
      creatineDone: (map['creatineDone'] as bool?) ?? false,
      stepsDone: (map['stepsDone'] as bool?) ?? false,
      sleepDone: (map['sleepDone'] as bool?) ?? false,
      mobilityDone: (map['mobilityDone'] as bool?) ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dateKey': dateKey,
      'creatineDone': creatineDone,
      'stepsDone': stepsDone,
      'sleepDone': sleepDone,
      'mobilityDone': mobilityDone,
    };
  }
}

class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.description,
    required this.unlocked,
  });

  final String id;
  final String title;
  final String description;
  final bool unlocked;
}
