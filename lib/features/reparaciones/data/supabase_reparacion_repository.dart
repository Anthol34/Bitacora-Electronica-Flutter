import '../../../core/errors/app_failure.dart';
import '../domain/reparacion.dart';
import '../domain/reparacion_repository.dart';
import 'supabase_reparacion_service.dart';

/// Implementación de [ReparacionRepository] respaldada por Supabase.
///
/// Traduce cualquier excepción técnica de red o PostgREST a [AppFailure].
class SupabaseReparacionRepository implements ReparacionRepository {
  const SupabaseReparacionRepository(this._service);

  final SupabaseReparacionService _service;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw ExceptionMapper.map(error);
    }
  }

  @override
  Future<List<Reparacion>> getReparaciones() {
    return _guard(_service.getReparaciones);
  }

  @override
  Future<Reparacion?> getReparacionById(int id) {
    return _guard(() => _service.getReparacionById(id));
  }

  @override
  Future<Reparacion> createReparacion(Reparacion reparacion) {
    return _guard(() => _service.createReparacion(reparacion));
  }

  @override
  Future<Reparacion> updateReparacion(Reparacion reparacion) {
    if (reparacion.id == null) {
      return Future.error(
        const AppFailure(
          'No se puede actualizar una reparación sin identificador.',
          code: 'missing_id',
        ),
      );
    }
    return _guard(() => _service.updateReparacion(reparacion));
  }

  @override
  Future<void> deleteReparacion(int id) {
    return _guard(() => _service.deleteReparacion(id));
  }
}
