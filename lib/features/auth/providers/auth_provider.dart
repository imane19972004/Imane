import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState, AuthStatus;
import '../../../core/models/user_profile.dart';
import '../../../core/services/supabase_service.dart';

// ─── Auth State ────────────────────────────────────────────────────────────

enum AuthStatus { loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserProfile? profile;
  final String? error;

  const AuthState({
    this.status = AuthStatus.loading,
    this.profile,
    this.error,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserProfile? profile,
    String? error,
  }) {
    return AuthState(
      status: status ?? this.status,
      profile: profile ?? this.profile,
      error: error ?? this.error,
    );
  }
}

// ─── Notifier ─────────────────────────────────────────────────────────────

class AuthNotifier extends StateNotifier<AuthState> {
  final SupabaseService _supabaseService;

  AuthNotifier(this._supabaseService) : super(const AuthState()) {
    _init();
  }

  void _init() {
    _supabaseService.authStateChanges.listen((authState) async {
      if (authState.session != null) {
        await _loadProfile();
      } else {
        state = const AuthState(status: AuthStatus.unauthenticated);
      }
    });

    // Check initial state
    if (_supabaseService.isAuthenticated) {
      _loadProfile();
    } else {
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _supabaseService.getUserProfile();
      if (profile != null) {
        state = AuthState(status: AuthStatus.authenticated, profile: profile);
      } else {
        // Create default profile for new user
        final user = _supabaseService.currentUser!;
        final newProfile = UserProfile(
          id: user.id,
          email: user.email,
          displayName: user.userMetadata?['display_name'] as String?,
          createdAt: DateTime.now(),
        );
        await _supabaseService.upsertUserProfile(newProfile);
        state = AuthState(status: AuthStatus.authenticated, profile: newProfile);
      }
    } catch (e) {
      state = AuthState(status: AuthStatus.error, error: e.toString());
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    String? displayName,
    Gender gender = Gender.unspecified,
  }) async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      await _supabaseService.signUpWithEmail(
        email: email,
        password: password,
        displayName: displayName,
        gender: gender,
      );
      return true;
    } catch (e) {
      state = AuthState(status: AuthStatus.error, error: _parseError(e));
      return false;
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      await _supabaseService.signInWithEmail(email: email, password: password);
      return true;
    } catch (e) {
      state = AuthState(status: AuthStatus.error, error: _parseError(e));
      return false;
    }
  }

  Future<void> signOut() async {
    await _supabaseService.signOut();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  Future<void> updateProfile(UserProfile profile) async {
    await _supabaseService.upsertUserProfile(profile);
    state = state.copyWith(profile: profile);
  }

  String _parseError(dynamic e) {
    if (e is AuthException) {
      return switch (e.message) {
        'Invalid login credentials' => 'Email ou mot de passe incorrect.',
        'Email not confirmed' => 'Veuillez confirmer votre email.',
        'User already registered' => 'Cet email est déjà utilisé.',
        _ => e.message,
      };
    }
    return 'Une erreur est survenue. Veuillez réessayer.';
  }
}

// ─── Provider ──────────────────────────────────────────────────────────────

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.read(supabaseServiceProvider));
});

final currentUserProfileProvider = Provider<UserProfile?>((ref) {
  return ref.watch(authProvider).profile;
});
