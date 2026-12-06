import 'auth_user.dart';

/// Contrato de repositorio para autenticación y gestión de sesión remota.
abstract class AuthRepository {
  /// Usuario actualmente autenticado en memoria, o `null` si no hay sesión.
  AuthUser? get currentUser;

  /// Flujo reactivo de cambios en la sesión del usuario autenticado.
  Stream<AuthUser?> get authStateChanges;

  /// Restaura la sesión válida almacenada de forma segura si existe.
  Future<AuthUser?> restoreSession();

  /// Inicia sesión con correo y contraseña en el servicio remoto.
  Future<AuthUser> signIn({
    required String email,
    required String password,
  });

  /// Registra una nueva cuenta de técnico con metadatos de perfil.
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required String nombre,
    required String especialidad,
  });

  /// Cierra la sesión actual y elimina el token persistido de forma segura.
  Future<void> signOut();
}
