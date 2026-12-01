import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/live_updates.dart';
import '../data/auth_repository.dart';
import '../domain/models.dart';

/// Estado global de autenticación.
sealed class AuthState {
  const AuthState();
}

class AuthLoading extends AuthState {
  const AuthLoading();
}

class Unauthenticated extends AuthState {
  const Unauthenticated();
}

class AuthRestoreFailed extends AuthState {
  const AuthRestoreFailed();
}

class Authenticated extends AuthState {
  const Authenticated(this.user);
  final User user;
}

class AuthController extends Notifier<AuthState> {
  LiveUpdates? _updates;
  int _generation = 0;
  @override
  AuthState build() {
    ref.onDispose(() {
      _generation++;
      _updates?.dispose();
    });
    _restoreSession();
    return const AuthLoading();
  }

  AuthRepository get _repo => ref.read(authRepositoryProvider);

  Future<void> _restoreSession() async {
    final generation = ++_generation;
    final tokens = ref.read(tokenStorageProvider);
    try {
      if (await tokens.hasSession) {
        final user = await _repo.me();
        if (generation != _generation) return;
        _authenticated(user);
        return;
      }
      if (generation == _generation) state = const Unauthenticated();
    } on ApiException catch (error) {
      if (generation != _generation) return;
      if (error.statusCode == 401 || error.statusCode == 403) {
        await tokens.clear();
        state = const Unauthenticated();
      } else {
        state = const AuthRestoreFailed();
      }
    } catch (_) {
      if (generation == _generation) state = const AuthRestoreFailed();
    }
  }

  Future<void> retryRestoreSession() async {
    state = const AuthLoading();
    await _restoreSession();
  }

  void _authenticated(User user) {
    final generation = ++_generation;
    state = Authenticated(user);
    _updates?.dispose();
    _updates = LiveUpdates(() async {
      if (state is! Authenticated) return;
      try {
        final user = await _repo.me();
        if (generation == _generation && state is Authenticated)
          state = Authenticated(user);
      } on ApiException catch (error) {
        if (generation == _generation &&
            (error.statusCode == 401 || error.statusCode == 403)) {
          _updates?.dispose();
          await ref.read(tokenStorageProvider).clear();
          state = const Unauthenticated();
        }
      }
    });
    _updates!.start();
  }

  Future<void> login(String email, String password) async {
    final session = await _repo.login(email: email, password: password);
    await ref
        .read(tokenStorageProvider)
        .save(access: session.accessToken, refresh: session.refreshToken);
    _authenticated(session.user);
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? invitationToken,
  }) async {
    final session = await _repo.register(
      fullName: fullName,
      email: email,
      password: password,
      phone: phone,
      invitationToken: invitationToken,
    );
    await ref
        .read(tokenStorageProvider)
        .save(access: session.accessToken, refresh: session.refreshToken);
    // Tras registro con invitación las membresías llegan en /users/me.
    final user = invitationToken != null ? await _repo.me() : session.user;
    _authenticated(user);
  }

  Future<void> recoverPassword(String email) =>
      _repo.requestPasswordRecovery(email);

  /// Refresca el perfil (ej. tras crear un paciente o aceptar invitación).
  Future<void> refreshProfile() async {
    if (state is! Authenticated) return;
    state = Authenticated(await _repo.me());
  }

  Future<void> logout() async {
    final generation = ++_generation;
    _updates?.dispose();
    final tokens = ref.read(tokenStorageProvider);
    final refresh = await tokens.refreshToken;
    if (refresh != null) {
      try {
        await _repo.logout(refresh);
      } catch (_) {/* best effort */}
    }
    if (generation == _generation) {
      await tokens.clear();
      state = const Unauthenticated();
    }
  }

  void onSessionExpired() {
    _generation++;
    _updates?.dispose();
    state = const Unauthenticated();
  }
}

final authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Usuario actual (null si no hay sesión).
final currentUserProvider = Provider<User?>((ref) {
  final state = ref.watch(authControllerProvider);
  return state is Authenticated ? state.user : null;
});
