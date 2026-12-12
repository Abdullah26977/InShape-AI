import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/firebase_bootstrap_service.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/utils/formatters.dart';
import '../domain/meal_models.dart';

class DailyBiometricLog {
  const DailyBiometricLog({
    required this.dateKey,
    required this.waterMl,
    this.weightKg,
    required this.updatedAt,
  });

  final String dateKey;
  final int waterMl;
  final double? weightKg;
  final DateTime updatedAt;

  factory DailyBiometricLog.fromMap(Map<String, dynamic> map) {
    return DailyBiometricLog(
      dateKey: (map['dateKey'] as String?) ??
          AppFormatters.dateKey(DateTime.now()),
      waterMl: (map['waterMl'] as num?)?.toInt() ?? 0,
      weightKg: (map['weightKg'] as num?)?.toDouble(),
      updatedAt: DateTime.tryParse((map['updatedAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'dateKey': dateKey,
      'waterMl': waterMl,
      if (weightKg != null) 'weightKg': weightKg,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }
}

class NutritionRepository {
  NutritionRepository({required LocalStoreService localStore})
      : _localStore = localStore;

  final LocalStoreService _localStore;

  bool get _canUseCloud =>
      FirebaseBootstrapService.isFirebaseAvailable &&
      FirebaseAuth.instance.currentUser != null;

  String _mealsKey(String uid) => 'inshape_meal_logs_$uid';
  String _dailyLogsKey(String uid) => 'inshape_daily_logs_$uid';

  Future<List<MealEntry>> loadMeals(String uid) async {
    if (_canUseCloud) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('meal_logs')
            .orderBy('loggedAt', descending: true)
            .limit(180)
            .get();
        final list = snap.docs
            .map((d) =>
                MealEntry.fromMap(_normalizeTimestamps(d.data()), id: d.id))
            .toList();
        await _localStore.writeJsonList(
          _mealsKey(uid),
          list.map((m) => m.toMap()).toList(),
        );
        return list;
      } catch (error) {
        debugPrint('Cloud meal_logs fallback to local: $error');
      }
    }

    final raw = await _localStore.readJsonList(_mealsKey(uid));
    final list = raw.map((e) => MealEntry.fromMap(e)).toList();
    list.sort((a, b) => b.loggedAt.compareTo(a.loggedAt));
    return list;
  }

  Future<void> addMeal(String uid, MealEntry meal) async {
    final existing = await loadMeals(uid);
    final updated = [meal, ...existing];
    await _localStore.writeJsonList(
      _mealsKey(uid),
      updated.map((m) => m.toMap()).toList(),
    );

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('meal_logs')
            .doc(meal.id)
            .set({
          'name': meal.mealName,
          'mealType': meal.mealType.id,
          'items': meal.items.map((i) => i.toMap()).toList(),
          'portionMultiplier': meal.portionMultiplier.clamp(0.25, 5.0),
          'calories': meal.calories.clamp(0, 10000),
          'proteinGrams': meal.proteinGrams.clamp(0, 1000),
          'carbsGrams': meal.carbsGrams.clamp(0, 2000),
          'fatsGrams': meal.fatsGrams.clamp(0, 500),
          'healthScore': meal.healthScore.clamp(0, 100),
          'coachTip': meal.coachTip,
          'loggedAt': Timestamp.fromDate(meal.loggedAt),
        });
      } catch (error) {
        debugPrint('Cloud meal_log sync deferred: $error');
      }
    }
  }

  Future<void> deleteMeal(String uid, String mealId) async {
    final existing = await loadMeals(uid);
    final updated = existing.where((m) => m.id != mealId).toList();
    await _localStore.writeJsonList(
      _mealsKey(uid),
      updated.map((m) => m.toMap()).toList(),
    );

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('meal_logs')
            .doc(mealId)
            .delete();
      } catch (error) {
        debugPrint('Cloud meal_log delete deferred: $error');
      }
    }
  }

  Future<List<DailyBiometricLog>> loadDailyLogs(String uid) async {
    if (_canUseCloud) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('daily_logs')
            .get();
        final list = snap.docs
            .map((d) => DailyBiometricLog.fromMap(_normalizeTimestamps(d.data())))
            .toList()
          ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
        await _localStore.writeJsonList(
          _dailyLogsKey(uid),
          list.map((d) => d.toMap()).toList(),
        );
        return list;
      } catch (error) {
        debugPrint('Cloud daily_logs fallback to local: $error');
      }
    }

    final raw = await _localStore.readJsonList(_dailyLogsKey(uid));
    final list = raw.map((e) => DailyBiometricLog.fromMap(e)).toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
    return list;
  }

  Future<DailyBiometricLog> upsertDailyLog(
    String uid, {
    required String dateKey,
    int? waterDeltaMl,
    int? absoluteWaterMl,
    double? weightKg,
  }) async {
    final all = await loadDailyLogs(uid);
    final existingIndex = all.indexWhere((l) => l.dateKey == dateKey);
    final current = existingIndex >= 0
        ? all[existingIndex]
        : DailyBiometricLog(
            dateKey: dateKey,
            waterMl: 0,
            updatedAt: DateTime.now(),
          );

    final nextWater = absoluteWaterMl ??
        (current.waterMl + (waterDeltaMl ?? 0)).clamp(0, 15000);
    final nextLog = DailyBiometricLog(
      dateKey: dateKey,
      waterMl: nextWater,
      weightKg: weightKg ?? current.weightKg,
      updatedAt: DateTime.now(),
    );

    final updatedList = [...all];
    if (existingIndex >= 0) {
      updatedList[existingIndex] = nextLog;
    } else {
      updatedList.add(nextLog);
    }
    updatedList.sort((a, b) => a.dateKey.compareTo(b.dateKey));

    await _localStore.writeJsonList(
      _dailyLogsKey(uid),
      updatedList.map((e) => e.toMap()).toList(),
    );

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('daily_logs')
            .doc(dateKey)
            .set({
          'dateKey': dateKey,
          'waterMl': nextLog.waterMl,
          if (nextLog.weightKg != null) 'weightKg': nextLog.weightKg,
          'updatedAt': Timestamp.fromDate(nextLog.updatedAt),
        });
      } catch (error) {
        debugPrint('Cloud daily_log sync deferred: $error');
      }
    }

    return nextLog;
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
