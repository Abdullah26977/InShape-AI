import '../../../core/services/local_store_service.dart';
import '../domain/workout_session_models.dart';

class WorkoutLogRepository {
  WorkoutLogRepository({required LocalStoreService localStore})
      : _localStore = localStore;

  final LocalStoreService _localStore;

  String _workoutsKey(String uid) => 'inshape_workouts_v1_$uid';
  String _measurementsKey(String uid) => 'inshape_measurements_v1_$uid';
  String _habitsKey(String uid) => 'inshape_habits_v1_$uid';

  Future<List<CompletedWorkoutLog>> loadWorkouts(String uid) async {
    final list = await _localStore.readJsonList(_workoutsKey(uid));
    return list.map(CompletedWorkoutLog.fromMap).toList()
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
  }

  Future<void> saveWorkout(String uid, CompletedWorkoutLog log) async {
    final current = await loadWorkouts(uid);
    final updated = [log, ...current].take(120).toList();
    await _localStore.writeJsonList(
      _workoutsKey(uid),
      updated.map((e) => e.toMap()).toList(),
    );
  }

  Future<List<BodyMeasurementLog>> loadMeasurements(String uid) async {
    final list = await _localStore.readJsonList(_measurementsKey(uid));
    return list.map(BodyMeasurementLog.fromMap).toList()
      ..sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
  }

  Future<void> saveMeasurement(String uid, BodyMeasurementLog log) async {
    final current = await loadMeasurements(uid);
    final updated = [log, ...current].take(90).toList();
    await _localStore.writeJsonList(
      _measurementsKey(uid),
      updated.map((e) => e.toMap()).toList(),
    );
  }

  Future<DailyHabitStatus> loadDailyHabits(String uid, String dateKey) async {
    final raw = await _localStore.readJsonMap('${_habitsKey(uid)}_$dateKey');
    if (raw == null) {
      return DailyHabitStatus(dateKey: dateKey);
    }
    return DailyHabitStatus.fromMap(raw);
  }

  Future<void> saveDailyHabits(String uid, DailyHabitStatus status) async {
    await _localStore.writeJsonMap(
      '${_habitsKey(uid)}_${status.dateKey}',
      status.toMap(),
    );
  }

  Future<void> clearAll(String uid) async {
    await _localStore.remove(_workoutsKey(uid));
    await _localStore.remove(_measurementsKey(uid));
  }
}
