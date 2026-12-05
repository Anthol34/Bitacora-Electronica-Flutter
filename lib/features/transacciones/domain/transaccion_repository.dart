import 'consumo_componente.dart';

/// Contrato abstracto de acceso a datos para consumos de componentes en reparaciones.
abstract class TransaccionRepository {
  /// Obtiene los consumos registrados, opcionalmente filtrados por [reparacionId].
  Future<List<ConsumoComponente>> getConsumos({int? reparacionId});

  /// Consulta un consumo específico por su identificador [id].
  Future<ConsumoComponente?> getConsumoById(int id);

  /// Registra atómicamente un consumo de componente y descuenta el stock remoto.
  Future<ConsumoComponente> registrarConsumo({
    required int reparacionId,
    required int componenteId,
    required int cantidad,
    String notas = '',
  });

  /// Elimina un consumo registrado y restaura atómicamente el stock en inventario.
  Future<void> eliminarConsumo(int consumoId);
}
