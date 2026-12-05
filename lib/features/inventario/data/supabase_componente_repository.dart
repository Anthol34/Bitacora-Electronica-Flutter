import '../../../core/errors/app_failure.dart';
import '../domain/componente.dart';
import '../domain/componente_repository.dart';
import 'supabase_componente_service.dart';

/// Implementación de [ComponenteRepository] respaldada por Supabase.
///
/// Traduce cualquier excepción técnica de red o PostgREST a [AppFailure].
class SupabaseComponenteRepository implements ComponenteRepository {
  const SupabaseComponenteRepository(this._service);

  final SupabaseComponenteService _service;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw ExceptionMapper.map(error);
    }
  }

  @override
  Future<List<Componente>> getComponentes() {
    return _guard(_service.getComponentes);
  }

  @override
  Future<Componente?> getComponenteById(int id) {
    return _guard(() => _service.getComponenteById(id));
  }

  @override
  Future<Componente> createComponente(Componente componente) {
    return _guard(() => _service.createComponente(componente));
  }

  @override
  Future<Componente> updateComponente(Componente componente) {
    if (componente.id == null) {
      return Future.error(
        const AppFailure(
          'No se puede actualizar un componente sin identificador.',
          code: 'missing_id',
        ),
      );
    }
    return _guard(() => _service.updateComponente(componente));
  }

  @override
  Future<void> deleteComponente(int id) {
    return _guard(() => _service.deleteComponente(id));
  }
}
