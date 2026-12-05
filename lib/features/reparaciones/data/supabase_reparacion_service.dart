import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/reparacion.dart';

/// Servicio remoto encargado exclusivamente de las llamadas a Supabase para `reparaciones`.
class SupabaseReparacionService {
  SupabaseReparacionService({SupabaseClient? client})
      : _client = client ?? SupabaseConfig.client;

  static const String tableName = 'reparaciones';

  final SupabaseClient _client;

  /// Consulta todas las reparaciones ordenadas por fecha de ingreso descendente.
  Future<List<Reparacion>> getReparaciones() async {
    final rows = await _client
        .from(tableName)
        .select()
        .order('fecha_ingreso', ascending: false);

    return rows
        .map((row) => Reparacion.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  /// Obtiene una reparación por [id], o `null` si no existe.
  Future<Reparacion?> getReparacionById(int id) async {
    final row = await _client
        .from(tableName)
        .select()
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return Reparacion.fromJson(Map<String, dynamic>.from(row));
  }

  /// Inserta una nueva reparación en PostgreSQL y retorna la fila creada.
  Future<Reparacion> createReparacion(Reparacion reparacion) async {
    final row = await _client
        .from(tableName)
        .insert(reparacion.toInsertJson())
        .select()
        .single();

    return Reparacion.fromJson(Map<String, dynamic>.from(row));
  }

  /// Actualiza una reparación existente en PostgreSQL y retorna la fila actualizada.
  Future<Reparacion> updateReparacion(Reparacion reparacion) async {
    final id = reparacion.id;
    if (id == null) {
      throw const AppFailure(
        'No se puede actualizar una reparación sin identificador.',
        code: 'missing_id',
      );
    }

    final row = await _client
        .from(tableName)
        .update(reparacion.toUpdateJson())
        .eq('id', id)
        .select()
        .single();

    return Reparacion.fromJson(Map<String, dynamic>.from(row));
  }

  /// Elimina una reparación existente por su [id].
  Future<void> deleteReparacion(int id) async {
    await _client.from(tableName).delete().eq('id', id);
  }
}
