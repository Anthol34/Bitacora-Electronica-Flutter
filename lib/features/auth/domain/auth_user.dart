/// Modelo de dominio inmutable para el técnico autenticado en el taller.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    this.nombre = '',
    this.especialidad = '',
  });

  final String id;
  final String email;
  final String nombre;
  final String especialidad;

  /// Nombre visible prioritario del técnico (con respaldo al correo).
  String get displayName => nombre.trim().isNotEmpty ? nombre.trim() : email;

  AuthUser copyWith({
    String? id,
    String? email,
    String? nombre,
    String? especialidad,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      nombre: nombre ?? this.nombre,
      especialidad: especialidad ?? this.especialidad,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AuthUser &&
        other.id == id &&
        other.email == email &&
        other.nombre == nombre &&
        other.especialidad == especialidad;
  }

  @override
  int get hashCode => Object.hash(id, email, nombre, especialidad);

  @override
  String toString() {
    return 'AuthUser(id: $id, email: $email, nombre: $nombre, especialidad: $especialidad)';
  }
}
