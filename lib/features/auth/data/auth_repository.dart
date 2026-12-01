import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/local_account_client.dart';
import '../domain/models.dart';

/// Contrato del repositorio de autenticación.
abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? invitationToken,
  });

  Future<void> requestPasswordRecovery(String email);

  Future<User> me();

  Future<void> logout(String refreshToken);
}

// ---------------------------------------------------------------------------
// Implementación HTTP (contra la Especificación de Endpoints v1)
// ---------------------------------------------------------------------------
class AuthRepositoryHttp implements AuthRepository {
  AuthRepositoryHttp(this._api);
  final ApiClient _api;

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    final data = await _api.post<Map<String, dynamic>>('/auth/login',
        data: {'email': email, 'password': password});
    final user = User.fromJson({
      ...data['user'] as Map<String, dynamic>,
      'memberships': data['memberships'],
    });
    return AuthSession(
      user: user,
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
  }

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? invitationToken,
  }) async {
    final data = await _api.post<Map<String, dynamic>>('/auth/register', data: {
      'full_name': fullName,
      'email': email,
      'password': password,
      if (phone != null && phone.isNotEmpty) 'phone': phone,
      if (invitationToken != null) 'invitation_token': invitationToken,
      'locale': 'es',
    });
    return AuthSession(
      user: User(
        userId: data['user_id'] as String,
        fullName: fullName,
        email: email,
        memberships: data['role'] != null
            ? [/* la membresía real llega en /users/me tras registro con invitación */]
            : const [],
      ),
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
  }

  @override
  Future<void> requestPasswordRecovery(String email) =>
      _api.post<void>('/auth/password/recovery', data: {'email': email});

  @override
  Future<User> me() async {
    final data = await _api.get<Map<String, dynamic>>('/users/me');
    return User.fromJson(data);
  }

  @override
  Future<void> logout(String refreshToken) =>
      _api.post<void>('/auth/logout', data: {'refresh_token': refreshToken});
}

// ---------------------------------------------------------------------------
// Implementación Mock (demo sin backend)
// ---------------------------------------------------------------------------
class AuthRepositoryMock implements AuthRepository {
  static const demoEmail = 'demo@agecare.app';
  static const demoPassword = 'agecare123';

  User? _currentUser;

  static final _demoUser = User(
    userId: 'u-demo-1',
    fullName: 'María González',
    email: demoEmail,
    memberships: const [
      Membership(patientId: 'p-elena', patientName: 'Elena', role: RoleType.family),
      Membership(patientId: 'p-jose', patientName: 'José', role: RoleType.family),
    ],
  );

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (email.toLowerCase() != demoEmail || password != demoPassword) {
      throw ApiException(
        statusCode: 401,
        code: 'INVALID_CREDENTIALS',
        message: 'Correo o contraseña incorrectos.',
      );
    }
    _currentUser = _demoUser;
    return AuthSession(user: _demoUser, accessToken: 'mock-access', refreshToken: 'mock-refresh');
  }

  @override
  Future<AuthSession> register({
    required String fullName,
    required String email,
    required String password,
    String? phone,
    String? invitationToken,
  }) async {
    await Future.delayed(const Duration(milliseconds: 400));
    if (email.toLowerCase() == demoEmail) {
      throw ApiException(
        statusCode: 409,
        code: 'EMAIL_ALREADY_EXISTS',
        message: 'Ya existe una cuenta con este correo electrónico.',
      );
    }
    _currentUser = User(userId: 'u-new', fullName: fullName, email: email);
    return AuthSession(
        user: _currentUser!, accessToken: 'mock-access', refreshToken: 'mock-refresh');
  }

  @override
  Future<void> requestPasswordRecovery(String email) async {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  @override
  Future<User> me() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _currentUser ?? _demoUser;
  }

  @override
  Future<void> logout(String refreshToken) async {
    _currentUser = null;
  }
}

class AuthRepositoryLocal implements AuthRepository {
  AuthRepositoryLocal(this.client);
  final LocalAccountClient client;
  final _demo = AuthRepositoryMock();

  AuthSession _session(Map<String, dynamic> data) => AuthSession(
      user: User.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
      accessToken: data['access_token'] as String,
      refreshToken: 'local-session');

  @override
  Future<AuthSession> login({required String email, required String password}) async {
    if (email.toLowerCase() == AuthRepositoryMock.demoEmail) {
      return _demo.login(email: email, password: password);
    }
    return _session(await client.call('/login',
        body: {'email': email, 'password': password}, public: true));
  }

  @override
  Future<AuthSession> register({required String fullName, required String email,
      required String password, String? phone, String? invitationToken}) async {
    if (invitationToken != null) {
      throw ApiException(statusCode: 422, code: 'LOCAL_INVITATION_UNAVAILABLE',
          message: 'Este registro local no admite invitaciones. Abre Crear cuenta desde el inicio.');
    }
    return _session(await client.call('/register', body: {
      'full_name': fullName, 'email': email, 'password': password,
    }, public: true));
  }

  @override
  Future<User> me() async {
    if (await client.tokens.accessToken == 'mock-access') return _demo.me();
    return User.fromJson(await client.call('/me'));
  }

  @override
  Future<void> logout(String refreshToken) async {
    if (await client.tokens.accessToken == 'mock-access') {
      await _demo.logout(refreshToken);
    } else {
      await client.call('/logout', body: {});
    }
  }

  @override
  Future<void> requestPasswordRecovery(String email) async {
    throw ApiException(statusCode: 422, code: 'LOCAL_RECOVERY_UNAVAILABLE',
        message: 'La recuperación por correo no está conectada en esta versión local.');
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.useMocks && AppConfig.connectLocalAccounts) {
    return AuthRepositoryLocal(ref.watch(localAccountClientProvider));
  }
  if (AppConfig.useMocks) return AuthRepositoryMock();
  return AuthRepositoryHttp(ref.watch(apiClientProvider));
});
