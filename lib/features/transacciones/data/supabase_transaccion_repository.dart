import '../../../core/errors/app_failure.dart';
import '../domain/consumo_componente.dart';
import '../domain/transaccion_repository.dart';
import 'supabase_transaccion_service.dart';

/// Implementación de [TransaccionRepository] respaldada por Supabase y RPCs atómicas.
///
/// Traduce cualquier excepción técnica de red o PostgREST a [AppFailure].
class SupabaseTransaccionRepository implements TransaccionRepository {
  const SupabaseTransaccionRepository(this._service);

  final SupabaseTransaccionService _service;

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (error) {
      throw ExceptionMapper.map(error);
    }
  }

  @override
  Future<List<ConsumoComponente>> getConsumos({int? reparacionId}) {
    return _guard(() => _service.getConsumos(reparacionId: reparacionId));
  }

  @override
  Future<ConsumoComponente?> getConsumoById(int id) {
    return _guard(() => _service.getConsumoById(id));
  }

  @override
  Future<ConsumoComponente> registrarConsumo({
    required int reparacionId,
    required int componenteId,
    required int cantidad,
    String notas = '',
  }) {
    return _guard(
      () => _service.registrarConsumo(
        reparacionId: reparacionId,
        componenteId: componenteId,
        cantidad: cantidad,
        notas: notas,
      ),
    );
  }

  @override
  Future<void> eliminarConsumo(int consumoId) {
    return _guard(() => _service.eliminarConsumo(consumoId));
  }
}
