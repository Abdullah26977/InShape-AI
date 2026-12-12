import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../../core/services/firebase_bootstrap_service.dart';
import '../../../core/services/local_store_service.dart';
import '../domain/reminder_settings.dart';

class ReminderRepository {
  ReminderRepository({required LocalStoreService localStore})
      : _localStore = localStore;

  final LocalStoreService _localStore;

  bool get _canUseCloud =>
      FirebaseBootstrapService.isFirebaseAvailable &&
      FirebaseAuth.instance.currentUser != null;

  String _key(String uid) => 'inshape_reminders_$uid';

  Future<ReminderSettings> load(String uid) async {
    if (_canUseCloud) {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('settings')
            .doc('reminders')
            .get();
        if (doc.exists && doc.data() != null) {
          final settings = ReminderSettings.fromMap(doc.data()!);
          await _localStore.writeJsonMap(_key(uid), settings.toMap());
          return settings;
        }
      } catch (error) {
        debugPrint('Cloud reminders load fallback to local: $error');
      }
    }

    final local = await _localStore.readJsonMap(_key(uid));
    if (local == null) return const ReminderSettings();
    return ReminderSettings.fromMap(local);
  }

  Future<void> save(String uid, ReminderSettings settings) async {
    await _localStore.writeJsonMap(_key(uid), settings.toMap());

    if (_canUseCloud) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('settings')
            .doc('reminders')
            .set({
          ...settings.toMap(),
          'updatedAt': Timestamp.fromDate(DateTime.now()),
        });
      } catch (error) {
        debugPrint('Cloud reminders sync deferred: $error');
      }
    }
  }
}
