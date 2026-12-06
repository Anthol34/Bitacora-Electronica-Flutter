import '../../../core/errors/app_failure.dart';
import '../../inventario/domain/componente.dart';
import '../../reparaciones/domain/reparacion.dart';
import 'consumo_componente.dart';
import 'transaccion_repository.dart';

/// Caso de uso de dominio para asignar componentes a una reparación aplicando
/// las reglas de negocio de estado y disponibilidad de stock.
class RegistrarConsumoUseCase {
  const RegistrarConsumoUseCase(this._repository);

  static const String estadoBloqueado = 'Terminado';

  final TransaccionRepository _repository;

  /// Valida las reglas de negocio y registra el consumo en [TransaccionRepository].
  Future<ConsumoComponente> call({
    required Reparacion reparacion,
    required Componente componente,
    required int cantidad,
    String notas = '',
  }) async {
    final reparacionId = reparacion.id;
    if (reparacionId == null) {
      throw const AppFailure(
        'La reparación seleccionada no tiene un identificador válido.',
        code: 'invalid_reparacion',
      );
    }

    if (reparacion.estado.trim() == estadoBloqueado) {
      throw const AppFailure(
        'No se pueden asignar componentes a una reparación en estado Terminado.',
        code: 'reparacion_terminada',
      );
    }

    final componenteId = componente.id;
    if (componenteId == null) {
      throw const AppFailure(
        'El componente seleccionado no tiene un identificador válido.',
        code: 'invalid_componente',
      );
    }

    if (cantidad <= 0) {
      throw const AppFailure(
        'La cantidad utilizada debe ser mayor a cero.',
        code: 'invalid_quantity',
      );
    }

    if (componente.cantidadStock < cantidad) {
      throw AppFailure(
        'Stock insuficiente para ${componente.nombre} '
        '(disponible: ${componente.cantidadStock}, solicitado: $cantidad).',
        code: 'insufficient_stock',
      );
    }

    return _repository.registrarConsumo(
      reparacionId: reparacionId,
      componenteId: componenteId,
      cantidad: cantidad,
      notas: notas.trim(),
    );
  }
}
