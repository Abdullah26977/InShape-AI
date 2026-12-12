class WorkoutSetSummary {
  const WorkoutSetSummary({
    required this.id,
    required this.exerciseId,
    required this.exerciseName,
    required this.reps,
    required this.targetReps,
    required this.formAccuracyPercent,
    required this.caloriesBurned,
    required this.durationSeconds,
    required this.formIssues,
    required this.completedAt,
  });

  final String id;
  final String exerciseId;
  final String exerciseName;
  final int reps;
  final int targetReps;
  final double formAccuracyPercent;
  final double caloriesBurned;
  final int durationSeconds;
  final List<String> formIssues;
  final DateTime completedAt;

  factory WorkoutSetSummary.fromMap(Map<String, dynamic> map, {String? id}) {
    final issues = (map['formIssues'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList() ??
        const [];
    return WorkoutSetSummary(
      id: id ?? (map['id'] as String? ?? ''),
      exerciseId: (map['exerciseId'] as String?) ?? 'squat',
      exerciseName: (map['exerciseName'] as String?) ?? 'Squat',
      reps: (map['reps'] as num?)?.toInt() ?? 0,
      targetReps: (map['targetReps'] as num?)?.toInt() ?? 10,
      formAccuracyPercent:
          (map['formAccuracyPercent'] as num?)?.toDouble() ?? 100.0,
      caloriesBurned: (map['caloriesBurned'] as num?)?.toDouble() ?? 0.0,
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 0,
      formIssues: issues,
      completedAt: DateTime.tryParse((map['completedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'reps': reps,
      'targetReps': targetReps,
      'formAccuracyPercent': formAccuracyPercent,
      'caloriesBurned': caloriesBurned,
      'durationSeconds': durationSeconds,
      'formIssues': formIssues,
      'completedAt': completedAt.toIso8601String(),
    };
  }
}
