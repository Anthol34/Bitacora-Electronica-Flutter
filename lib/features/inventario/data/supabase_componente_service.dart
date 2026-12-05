import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/componente.dart';

/// Servicio remoto encargado exclusivamente de las llamadas a Supabase para `componentes`.
class SupabaseComponenteService {
  SupabaseComponenteService({SupabaseClient? client})
      : _client = client ?? SupabaseConfig.client;

  static const String tableName = 'componentes';

  final SupabaseClient _client;

  /// Consulta todos los componentes ordenados alfabéticamente por nombre.
  Future<List<Componente>> getComponentes() async {
    final rows = await _client
        .from(tableName)
        .select()
        .order('nombre', ascending: true);

    return rows
        .map((row) => Componente.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  /// Obtiene un componente por [id], o `null` si no existe.
  Future<Componente?> getComponenteById(int id) async {
    final row = await _client
        .from(tableName)
        .select()
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;
    return Componente.fromJson(Map<String, dynamic>.from(row));
  }

  /// Inserta un nuevo componente en PostgreSQL y retorna la fila creada.
  Future<Componente> createComponente(Componente componente) async {
    final row = await _client
        .from(tableName)
        .insert(componente.toInsertJson())
        .select()
        .single();

    return Componente.fromJson(Map<String, dynamic>.from(row));
  }

  /// Actualiza un componente existente en PostgreSQL y retorna la fila actualizada.
  Future<Componente> updateComponente(Componente componente) async {
    final id = componente.id;
    if (id == null) {
      throw const AppFailure(
        'No se puede actualizar un componente sin identificador.',
        code: 'missing_id',
      );
    }

    final row = await _client
        .from(tableName)
        .update(componente.toUpdateJson())
        .eq('id', id)
        .select()
        .single();

    return Componente.fromJson(Map<String, dynamic>.from(row));
  }

  /// Elimina un componente existente por su [id].
  Future<void> deleteComponente(int id) async {
    await _client.from(tableName).delete().eq('id', id);
  }
}
