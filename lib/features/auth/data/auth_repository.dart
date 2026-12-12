import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/services/firebase_bootstrap_service.dart';
import '../../../core/services/local_store_service.dart';
import '../domain/app_auth_user.dart';

class AuthRepository {
  AuthRepository({required LocalStoreService localStore})
      : _localStore = localStore;

  static const String _localUserKey = 'inshape_local_auth_user_v1';
  final LocalStoreService _localStore;
  bool _googleInitialized = false;

  Future<AppAuthUser?> restoreSession() async {
    if (FirebaseBootstrapService.isFirebaseAvailable) {
      final fbUser = FirebaseAuth.instance.currentUser;
      if (fbUser != null) {
        return AppAuthUser(
          uid: fbUser.uid,
          email: fbUser.email ?? '',
          displayName: fbUser.displayName ?? 'Athlete',
          isLocalDemo: false,
        );
      }
    }

    final saved = await _localStore.readJsonMap(_localUserKey);
    if (saved == null) return null;
    return AppAuthUser.fromMap(saved);
  }

  Future<AppAuthUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!FirebaseBootstrapService.isFirebaseAvailable) {
      throw StateError(
        'Firebase is not configured yet. Use Offline Demo Mode or run flutterfire configure.',
      );
    }

    final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Unable to retrieve signed-in Firebase user.');
    }

    return AppAuthUser(
      uid: user.uid,
      email: user.email ?? email.trim(),
      displayName: user.displayName ?? email.split('@').first,
      isLocalDemo: false,
    );
  }

  Future<AppAuthUser> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    if (!FirebaseBootstrapService.isFirebaseAvailable) {
      final demoUser = AppAuthUser(
        uid: 'local_${email.trim().hashCode.abs()}',
        email: email.trim(),
        displayName: displayName.trim().isEmpty ? 'Athlete' : displayName.trim(),
        isLocalDemo: true,
      );
      await _localStore.writeJsonMap(_localUserKey, demoUser.toMap());
      return demoUser;
    }

    final credential =
        await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw StateError('Account created without user record.');
    }

    if (displayName.trim().isNotEmpty) {
      await user.updateDisplayName(displayName.trim());
    }

    return AppAuthUser(
      uid: user.uid,
      email: user.email ?? email.trim(),
      displayName: displayName.trim().isEmpty
          ? (user.displayName ?? 'Athlete')
          : displayName.trim(),
      isLocalDemo: false,
    );
  }

  Future<AppAuthUser?> signInWithGoogle() async {
    if (!FirebaseBootstrapService.isFirebaseAvailable) {
      throw StateError(
        'Google Sign-In requires Firebase project configuration (flutterfire configure).',
      );
    }

    if (kIsWeb) {
      final provider = GoogleAuthProvider();
      final credential =
          await FirebaseAuth.instance.signInWithPopup(provider);
      final user = credential.user;
      if (user == null) return null;
      return AppAuthUser(
        uid: user.uid,
        email: user.email ?? '',
        displayName: user.displayName ?? 'Athlete',
        isLocalDemo: false,
      );
    }

    if (!_googleInitialized) {
      await GoogleSignIn.instance.initialize();
      _googleInitialized = true;
    }

    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );
    final authResult =
        await FirebaseAuth.instance.signInWithCredential(credential);
    final user = authResult.user;
    if (user == null) return null;

    return AppAuthUser(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName ?? 'Athlete',
      isLocalDemo: false,
    );
  }

  Future<AppAuthUser> signInOfflineDemo({String name = 'Demo Athlete'}) async {
    final demoUser = AppAuthUser(
      uid: 'demo_athlete',
      email: 'demo@inshape.ai',
      displayName: name,
      isLocalDemo: true,
    );
    await _localStore.writeJsonMap(_localUserKey, demoUser.toMap());
    return demoUser;
  }

  Future<void> signOut() async {
    await _localStore.remove(_localUserKey);
    if (FirebaseBootstrapService.isFirebaseAvailable) {
      if (!kIsWeb && _googleInitialized) {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (error) {
          debugPrint('Google sign-out skipped: $error');
        }
      }
      await FirebaseAuth.instance.signOut();
    }
  }
}
