import '../../../core/errors/app_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';
import 'supabase_auth_service.dart';

/// Implementación de [AuthRepository] respaldada por [SupabaseAuthService].
///
/// Encapsula las excepciones técnicas del SDK de Supabase en [AppFailure].
class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository({required this.authService});

  final SupabaseAuthService authService;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw ExceptionMapper.map(error);
    }
  }

  @override
  AuthUser? get currentUser => authService.currentUser;

  @override
  Stream<AuthUser?> get authStateChanges => authService.authStateChanges;

  @override
  Future<AuthUser?> restoreSession() async {
    try {
      return await authService.restoreSession();
    } catch (_) {
      // Si la sesión almacenada expiró o ya no es válida, se limpia para exigir login.
      try {
        await authService.signOut();
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) {
    return _guard(
      () => authService.signIn(email: email, password: password),
    );
  }

  @override
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required String nombre,
    required String especialidad,
  }) {
    return _guard(
      () => authService.signUp(
        email: email,
        password: password,
        nombre: nombre,
        especialidad: especialidad,
      ),
    );
  }

  @override
  Future<void> signOut() {
    return _guard(authService.signOut);
  }
}
