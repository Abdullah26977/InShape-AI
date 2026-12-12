import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/firebase_bootstrap_service.dart';
import '../../../core/services/local_store_service.dart';
import '../domain/pose_session_models.dart';

class PoseSessionRepository {
  PoseSessionRepository({required LocalStoreService localStore})
      : _localStore = localStore;

  final LocalStoreService _localStore;

  bool get _canUseCloud =>
      FirebaseBootstrapService.isFirebaseAvailable &&
      FirebaseAuth.instance.currentUser != null;

  String _key(String uid) => 'inshape_workout_sessions_$uid';

  Future<List<WorkoutSetSummary>> loadSessions(String uid) async {
    if (_canUseCloud) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('workout_sessions')
            .orderBy('completedAt', descending: true)
            .limit(120)
            .get();
        final list = snap.docs
            .map((d) => WorkoutSetSummary.fromMap(
                  _normalizeTimestamps(d.data()),
                  id: d.id,
                ))
            .toList();
        await _localStore.writeJsonList(
          _key(uid),
          list.map((s) => s.toMap()).toList(),
        );
        return list;
      } catch (error) {
        debugPrint('Cloud workout_sessions fallback to local: $error');
      }
    }

    final local = await _localStore.readJsonList(_key(uid));
    final parsed = local.map((e) => WorkoutSetSummary.fromMap(e)).toList();
    parsed.sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return parsed;
  }

  Future<void> saveSession(String uid, WorkoutSetSummary session) async {
    final current = await loadSessions(uid);
    final updated = [session, ...current];
    if (updated.length > 200) {
      updated.removeRange(200, updated.length);
    }
    await _localStore.writeJsonList(
      _key(uid),
      updated.map((e) => e.toMap()).toList(),
    );

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('workout_sessions')
            .doc(session.id)
            .set({
          'exerciseId': session.exerciseId,
          'exerciseName': session.exerciseName,
          'reps': session.reps,
          'targetReps': session.targetReps < 1 ? 1 : session.targetReps,
          'formAccuracyPercent': session.formAccuracyPercent.clamp(0, 100),
          'caloriesBurned': session.caloriesBurned.clamp(0, 5000),
          'durationSeconds': session.durationSeconds.clamp(0, 36000),
          'formIssues': session.formIssues.take(50).toList(),
          'completedAt': Timestamp.fromDate(session.completedAt),
        });
      } catch (error) {
        debugPrint('Cloud workout_session sync deferred: $error');
      }
    }
  }

  Map<String, dynamic> _normalizeTimestamps(Map<String, dynamic> source) {
    final out = <String, dynamic>{};
    for (final entry in source.entries) {
      final val = entry.value;
      out[entry.key] = val is Timestamp ? val.toDate().toIso8601String() : val;
    }
    return out;
  }
}
