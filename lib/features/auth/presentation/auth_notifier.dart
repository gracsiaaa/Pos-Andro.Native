import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';

enum AuthStatus { initializing, unauthenticated, authenticated }

class AuthState {
  const AuthState({
    required this.status,
    this.user,
    this.isBusy = false,
    this.errorMessage,
  });

  const AuthState.initializing()
    : status = AuthStatus.initializing,
      user = null,
      isBusy = false,
      errorMessage = null;

  const AuthState.unauthenticated({this.errorMessage})
    : status = AuthStatus.unauthenticated,
      user = null,
      isBusy = false;

  const AuthState.authenticated(UserModel this.user)
    : status = AuthStatus.authenticated,
      isBusy = false,
      errorMessage = null;

  final AuthStatus status;
  final UserModel? user;
  final bool isBusy;
  final String? errorMessage;

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool clearUser = false,
    bool? isBusy,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      isBusy: isBusy ?? this.isBusy,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  bool _initialized = false;

  @override
  AuthState build() {
    return const AuthState.initializing();
  }

  /// Initializes SQLite DB + demo seed, then validates any remembered session (`AUTH-001`, `AUTH-BR-003`).
  Future<void> initialize() async {
    if (_initialized && state.status != AuthStatus.initializing) {
      return;
    }
    _initialized = true;
    state = const AuthState.initializing();

    try {
      await ref.read(appDatabaseProvider).database;
      final sessionUser = await ref
          .read(authServiceProvider)
          .restoreRememberedSession();

      if (sessionUser != null) {
        state = AuthState.authenticated(sessionUser);
      } else {
        state = const AuthState.unauthenticated();
      }
    } catch (_) {
      state = const AuthState.unauthenticated(
        errorMessage:
            'Gagal menyiapkan database lokal. Silakan coba masuk ulang.',
      );
    }
  }

  Future<UserModel> login({
    required String email,
    required String password,
    bool rememberDevice = false,
  }) async {
    state = state.copyWith(isBusy: true, clearError: true);
    try {
      final user = await ref
          .read(authServiceProvider)
          .login(
            email: email,
            password: password,
            rememberDevice: rememberDevice,
          );
      state = AuthState.authenticated(user);
      return user;
    } on AppException catch (e) {
      state = AuthState.unauthenticated(errorMessage: e.message);
      rethrow;
    } catch (_) {
      const msg = 'Terjadi kesalahan saat masuk. Silakan coba lagi.';
      state = const AuthState.unauthenticated(errorMessage: msg);
      throw const AppException(msg);
    }
  }

  /// Re-validates the active session against SQLite (`AUTH-BR-001`, `AUTH-BR-003`).
  Future<bool> revalidateCurrentSession() async {
    final current = state.user;
    if (current == null) {
      state = const AuthState.unauthenticated();
      return false;
    }

    final fresh = await ref
        .read(authServiceProvider)
        .revalidateUser(current.id);
    if (fresh == null) {
      state = const AuthState.unauthenticated(
        errorMessage: 'Akun Anda telah dinonaktifkan.',
      );
      return false;
    }

    state = AuthState.authenticated(fresh);
    return true;
  }

  Future<void> resetDemoData() async {
    final user = state.user;
    if (user == null) throw const AuthenticationException('Sesi tidak aktif.');
    await ref.read(authServiceProvider).resetDemoData(user);
    state = const AuthState.unauthenticated();
  }

  Future<void> logout() async {
    await ref.read(authServiceProvider).logout();
    state = const AuthState.unauthenticated();
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }
}

final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
