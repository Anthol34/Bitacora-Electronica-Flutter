import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../domain/consumo_componente.dart';

/// Servicio remoto encargado exclusivamente de las llamadas a Supabase para
/// `reparacion_componente` y sus RPCs atómicas de stock.
class SupabaseTransaccionService {
  SupabaseTransaccionService({SupabaseClient? client})
      : _client = client ?? SupabaseConfig.client;

  static const String tableName = 'reparacion_componente';
  static const String registrarConsumoRpc = 'registrar_consumo_componente';
  static const String eliminarConsumoRpc = 'eliminar_consumo_componente';
  static const String _selectWithRelations =
      '*, reparaciones(*), componentes(*)';

  final SupabaseClient _client;

  /// Consulta los consumos con los datos relacionados de reparación y componente.
  Future<List<ConsumoComponente>> getConsumos({int? reparacionId}) async {
    var query = _client.from(tableName).select(_selectWithRelations);
    if (reparacionId != null) {
      query = query.eq('reparacion_id', reparacionId);
    }

    final rows = await query.order('fecha_asignacion', ascending: false);
    return rows
        .map(
          (row) => ConsumoComponente.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList();
  }

  /// Consulta un consumo por [id] incluyendo los registros relacionados.
  Future<ConsumoComponente?> getConsumoById(int id) async {
    final row = await _client
        .from(tableName)
        .select(_selectWithRelations)
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return ConsumoComponente.fromJson(Map<String, dynamic>.from(row));
  }

  /// Ejecuta la RPC `registrar_consumo_componente` en PostgreSQL y devuelve el registro creado.
  Future<ConsumoComponente> registrarConsumo({
    required int reparacionId,
    required int componenteId,
    required int cantidad,
    String notas = '',
  }) async {
    final result = await _client.rpc<dynamic>(
      registrarConsumoRpc,
      params: {
        'p_reparacion_id': reparacionId,
        'p_componente_id': componenteId,
        'p_cantidad': cantidad,
        'p_notas': notas,
      },
    );

    final consumoId = result is num
        ? result.toInt()
        : int.tryParse(result?.toString() ?? '');
    if (consumoId == null) {
      throw const FormatException(
        'El servidor no devolvió un identificador válido para el consumo.',
      );
    }

    final created = await getConsumoById(consumoId);
    if (created != null) return created;

    return ConsumoComponente(
      id: consumoId,
      reparacionId: reparacionId,
      componenteId: componenteId,
      cantidadUtilizada: cantidad,
      notasInstalacion: notas,
    );
  }

  /// Ejecuta la RPC `eliminar_consumo_componente` para eliminar el consumo y restaurar stock.
  Future<void> eliminarConsumo(int consumoId) async {
    await _client.rpc<void>(
      eliminarConsumoRpc,
      params: {'p_consumo_id': consumoId},
    );
  }
}
