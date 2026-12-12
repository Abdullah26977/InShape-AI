import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/firebase_bootstrap_service.dart';
import '../../../core/services/local_store_service.dart';
import '../domain/coach_message.dart';
import '../domain/fitness_profile.dart';
import '../domain/workout_plan.dart';

class PlanRepository {
  PlanRepository({required LocalStoreService localStore})
      : _localStore = localStore;

  final LocalStoreService _localStore;

  bool get _canUseCloud =>
      FirebaseBootstrapService.isFirebaseAvailable &&
      FirebaseAuth.instance.currentUser != null;

  String _profileKey(String uid) => 'inshape_profile_$uid';
  String _planKey(String uid) => 'inshape_active_plan_$uid';
  String _messagesKey(String uid) => 'inshape_coach_messages_$uid';

  Future<FitnessProfile?> loadProfile(String uid) async {
    if (_canUseCloud) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();
        if (doc.exists && doc.data() != null) {
          final normalized = _normalizeTimestamps(doc.data()!);
          final profile = FitnessProfile.fromMap(normalized, fallbackUid: uid);
          await _localStore.writeJsonMap(_profileKey(uid), profile.toMap());
          return profile;
        }
      } catch (error) {
        debugPrint('Cloud profile fetch fallback to local: $error');
      }
    }

    final local = await _localStore.readJsonMap(_profileKey(uid));
    if (local == null) return null;
    return FitnessProfile.fromMap(local, fallbackUid: uid);
  }

  Future<void> saveProfile(FitnessProfile profile) async {
    await _localStore.writeJsonMap(_profileKey(profile.uid), profile.toMap());

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(profile.uid)
            .set({
          'email': profile.email,
          'displayName': profile.displayName,
          'gender': profile.sex.id,
          'age': profile.age,
          'heightCm': profile.heightCm,
          'weightKg': profile.weightKg,
          'targetWeightKg': profile.targetWeightKg,
          'goal': profile.goal.id,
          'activityLevel': profile.activityLevel.id,
          'environment': profile.environment.id,
          'daysPerWeek': profile.daysPerWeek,
          'bmr': profile.bmr,
          'tdee': profile.tdee,
          'dailyCalories': profile.dailyCalories,
          'proteinGrams': profile.proteinGrams,
          'carbsGrams': profile.carbsGrams,
          'fatsGrams': profile.fatsGrams,
          'onboardingCompleted': profile.onboardingCompleted,
          'updatedAt': Timestamp.fromDate(profile.updatedAt),
        }, SetOptions(merge: true));
      } catch (error) {
        debugPrint('Cloud profile sync deferred: $error');
      }
    }
  }

  Future<WorkoutPlan?> loadActivePlan(String uid) async {
    if (_canUseCloud) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('plans')
            .doc('active_plan')
            .get();
        if (doc.exists && doc.data() != null) {
          final normalized = _normalizeTimestamps(doc.data()!);
          final plan = WorkoutPlan.fromMap(normalized, id: doc.id);
          await _localStore.writeJsonMap(_planKey(uid), plan.toMap());
          return plan;
        }
      } catch (error) {
        debugPrint('Cloud plan fetch fallback to local: $error');
      }
    }

    final local = await _localStore.readJsonMap(_planKey(uid));
    if (local == null) return null;
    return WorkoutPlan.fromMap(local);
  }

  Future<void> saveActivePlan(String uid, WorkoutPlan plan) async {
    await _localStore.writeJsonMap(_planKey(uid), plan.toMap());

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('plans')
            .doc('active_plan')
            .set({
          'title': plan.title,
          'goal': plan.goal.id,
          'dailyCalories': plan.dailyCalories,
          'proteinGrams': plan.proteinGrams,
          'carbsGrams': plan.carbsGrams,
          'fatsGrams': plan.fatsGrams,
          'coachSummary': plan.coachSummary,
          'days': plan.days.map((d) => d.toMap()).toList(),
          'createdAt': Timestamp.fromDate(plan.createdAt),
          'updatedAt': Timestamp.fromDate(plan.updatedAt),
        });
      } catch (error) {
        debugPrint('Cloud active_plan sync deferred: $error');
      }
    }
  }

  Future<List<CoachMessage>> loadMessages(String uid) async {
    if (_canUseCloud) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('coach_messages')
            .orderBy('createdAt', descending: false)
            .limit(40)
            .get();
        final msgs = snap.docs
            .map((d) => CoachMessage.fromMap(_normalizeTimestamps(d.data()), id: d.id))
            .toList();
        await _localStore.writeJsonList(
          _messagesKey(uid),
          msgs.map((m) => m.toMap()).toList(),
        );
        return msgs;
      } catch (error) {
        debugPrint('Cloud coach messages fallback to local: $error');
      }
    }

    final list = await _localStore.readJsonList(_messagesKey(uid));
    return list.map((m) => CoachMessage.fromMap(m)).toList();
  }

  Future<void> appendMessage(String uid, CoachMessage message) async {
    final existing = await _localStore.readJsonList(_messagesKey(uid));
    final updated = [...existing, message.toMap()];
    if (updated.length > 50) {
      updated.removeRange(0, updated.length - 50);
    }
    await _localStore.writeJsonList(_messagesKey(uid), updated);

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('coach_messages')
            .doc(message.id)
            .set({
          'role': message.role,
          'content': message.content,
          'createdAt': Timestamp.fromDate(message.createdAt),
        });
      } catch (error) {
        debugPrint('Cloud coach message sync deferred: $error');
      }
    }
  }

  Map<String, dynamic> _normalizeTimestamps(Map<String, dynamic> source) {
    final out = <String, dynamic>{};
    for (final entry in source.entries) {
      final value = entry.value;
      if (value is Timestamp) {
        out[entry.key] = value.toDate().toIso8601String();
      } else {
        out[entry.key] = value;
      }
    }
    return out;
  }
}
