import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/core_providers.dart';
import '../data/auth_repository.dart';
import '../domain/app_auth_user.dart';

class AuthState {
  const AuthState({
    this.user,
    this.isInitializing = true,
    this.isSubmitting = false,
    this.errorMessage,
  });

  final AppAuthUser? user;
  final bool isInitializing;
  final bool isSubmitting;
  final String? errorMessage;

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    AppAuthUser? user,
    bool clearUser = false,
    bool? isInitializing,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isInitializing: isInitializing ?? this.isInitializing,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(localStore: ref.watch(localStoreServiceProvider));
});

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    unawaited(Future<void>.microtask(_restore));
    return const AuthState(isInitializing: true);
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _restore() async {
    try {
      final restored = await _repo.restoreSession();
      state = AuthState(user: restored, isInitializing: false);
    } catch (error) {
      state = AuthState(
        isInitializing: false,
        errorMessage: error.toString(),
      );
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repo.signInWithEmail(email: email, password: password);
      state = AuthState(user: user, isInitializing: false);
      return true;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.toString().replaceFirst('Bad state: ', ''),
      );
      return false;
    }
  }

  Future<bool> signUpWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repo.signUpWithEmail(
        displayName: displayName,
        email: email,
        password: password,
      );
      state = AuthState(user: user, isInitializing: false);
      return true;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.toString().replaceFirst('Bad state: ', ''),
      );
      return false;
    }
  }

  Future<bool> signInWithGoogle() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      final user = await _repo.signInWithGoogle();
      if (user == null) {
        state = state.copyWith(isSubmitting: false);
        return false;
      }
      state = AuthState(user: user, isInitializing: false);
      return true;
    } catch (error) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: error.toString().replaceFirst('Bad state: ', ''),
      );
      return false;
    }
  }

  Future<void> continueOfflineDemo() async {
    state = state.copyWith(isSubmitting: true, clearError: true);
    final user = await _repo.signInOfflineDemo();
    state = AuthState(user: user, isInitializing: false);
  }

  Future<void> signOut() async {
    await _repo.signOut();
    state = const AuthState(user: null, isInitializing: false);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }
}
