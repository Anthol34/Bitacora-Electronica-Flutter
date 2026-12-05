import 'reparacion.dart';

/// Contrato abstracto de acceso a datos remotos para reparaciones.
abstract class ReparacionRepository {
  /// Obtiene la lista completa de reparaciones ordenadas por ingreso reciente.
  Future<List<Reparacion>> getReparaciones();

  /// Consulta una reparación específica por su identificador [id].
  Future<Reparacion?> getReparacionById(int id);

  /// Registra una nueva reparación y devuelve la entidad creada por el servidor.
  Future<Reparacion> createReparacion(Reparacion reparacion);

  /// Actualiza una reparación existente y devuelve su estado actualizado.
  Future<Reparacion> updateReparacion(Reparacion reparacion);

  /// Elimina una reparación por su identificador [id].
  Future<void> deleteReparacion(int id);
}
