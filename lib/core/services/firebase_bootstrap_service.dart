import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../firebase_options.dart';

/// Safely initializes Firebase when platform config is present, falling back
/// gracefully to local offline mode if `flutterfire configure` has not been run yet.
class FirebaseBootstrapService {
  FirebaseBootstrapService._();

  static bool _initialized = false;
  static bool _firebaseAvailable = false;
  static String? _lastError;

  static bool get isFirebaseAvailable => _firebaseAvailable;
  static String? get lastError => _lastError;

  static Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (!DefaultFirebaseOptions.isConfigured) {
      _firebaseAvailable = false;
      _lastError =
          'Firebase is using placeholder options. Running in Local Demo Mode until flutterfire configure is executed.';
      debugPrint(_lastError);
      return;
    }

    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _firebaseAvailable = true;
    } catch (error) {
      _firebaseAvailable = false;
      _lastError = 'Firebase initialization skipped ($error). Local Mode active.';
      debugPrint(_lastError);
    }
  }
}
