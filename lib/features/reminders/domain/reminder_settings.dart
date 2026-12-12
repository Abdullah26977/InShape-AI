class ReminderSettings {
  const ReminderSettings({
    this.workoutsEnabled = true,
    this.workoutHour = 18,
    this.workoutMinute = 0,
    this.mealsEnabled = true,
    this.hydrationEnabled = true,
    this.hydrationIntervalHours = 2,
    this.ttsFeedbackEnabled = true,
  });

  final bool workoutsEnabled;
  final int workoutHour;
  final int workoutMinute;
  final bool mealsEnabled;
  final bool hydrationEnabled;
  final int hydrationIntervalHours;
  final bool ttsFeedbackEnabled;

  factory ReminderSettings.fromMap(Map<String, dynamic> map) {
    return ReminderSettings(
      workoutsEnabled: (map['workoutsEnabled'] as bool?) ?? true,
      workoutHour: ((map['workoutHour'] as num?)?.toInt() ?? 18).clamp(0, 23),
      workoutMinute:
          ((map['workoutMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
      mealsEnabled: (map['mealsEnabled'] as bool?) ?? true,
      hydrationEnabled: (map['hydrationEnabled'] as bool?) ?? true,
      hydrationIntervalHours:
          ((map['hydrationIntervalHours'] as num?)?.toInt() ?? 2).clamp(1, 4),
      ttsFeedbackEnabled: (map['ttsFeedbackEnabled'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'workoutsEnabled': workoutsEnabled,
      'workoutHour': workoutHour,
      'workoutMinute': workoutMinute,
      'mealsEnabled': mealsEnabled,
      'hydrationEnabled': hydrationEnabled,
      'hydrationIntervalHours': hydrationIntervalHours,
      'ttsFeedbackEnabled': ttsFeedbackEnabled,
    };
  }

  ReminderSettings copyWith({
    bool? workoutsEnabled,
    int? workoutHour,
    int? workoutMinute,
    bool? mealsEnabled,
    bool? hydrationEnabled,
    int? hydrationIntervalHours,
    bool? ttsFeedbackEnabled,
  }) {
    return ReminderSettings(
      workoutsEnabled: workoutsEnabled ?? this.workoutsEnabled,
      workoutHour: workoutHour ?? this.workoutHour,
      workoutMinute: workoutMinute ?? this.workoutMinute,
      mealsEnabled: mealsEnabled ?? this.mealsEnabled,
      hydrationEnabled: hydrationEnabled ?? this.hydrationEnabled,
      hydrationIntervalHours:
          hydrationIntervalHours ?? this.hydrationIntervalHours,
      ttsFeedbackEnabled: ttsFeedbackEnabled ?? this.ttsFeedbackEnabled,
    );
  }
}
