import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/auth_user.dart';

/// Servicio remoto encargado exclusivamente de las operaciones de Supabase Auth.
class SupabaseAuthService {
  SupabaseAuthService({sb.SupabaseClient? client})
    : _client = client ?? SupabaseConfig.client;

  final sb.SupabaseClient _client;

  /// Usuario actual si existe una sesión activa y vigente en Supabase.
  AuthUser? get currentUser {
    final session = _client.auth.currentSession;
    final user = session?.user ?? _client.auth.currentUser;
    if (session == null || user == null) return null;
    return _mapUser(user);
  }

  /// Emite cambios del estado de autenticación provenientes del SDK de Supabase.
  Stream<AuthUser?> get authStateChanges {
    return _client.auth.onAuthStateChange.map((authState) {
      final session = authState.session;
      if (session == null) return null;
      return _mapUser(session.user);
    });
  }

  /// Verifica la sesión restaurada por [SecureLocalStorage] al iniciar la app.
  Future<AuthUser?> restoreSession() async {
    final session = _client.auth.currentSession;
    if (session == null) return null;

    if (session.isExpired) {
      final refreshed = await _client.auth.refreshSession();
      final user = refreshed.session?.user;
      return user == null ? null : _mapUser(user);
    }

    return _mapUser(session.user);
  }

  /// Inicia sesión con correo y contraseña en Supabase Auth.
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );

    final user = response.user;
    if (user == null || response.session == null) {
      throw const AppFailure(
        'No se pudo iniciar sesión. Intenta nuevamente.',
        code: 'empty_session',
      );
    }

    return _mapUser(user);
  }

  /// Registra un nuevo técnico en Supabase Auth guardando nombre y especialidad.
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required String nombre,
    required String especialidad,
  }) async {
    final response = await _client.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'nombre': nombre.trim(),
        'especialidad': especialidad.trim(),
      },
    );

    final user = response.user;
    if (user == null) {
      throw const AppFailure(
        'No se pudo completar el registro. Intenta nuevamente.',
        code: 'signup_failed',
      );
    }

    if (response.session == null) {
      throw const AppFailure(
        'Cuenta creada. Revisa tu correo para confirmarla antes de iniciar sesión.',
        code: 'email_confirmation_required',
      );
    }

    return _mapUser(user);
  }

  /// Cierra sesión remota y limpia la sesión almacenada en `SecureLocalStorage`.
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  AuthUser _mapUser(sb.User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    return AuthUser(
      id: user.id,
      email: user.email ?? '',
      nombre: (metadata['nombre'] as String? ?? '').trim(),
      especialidad: (metadata['especialidad'] as String? ?? '').trim(),
    );
  }
}
