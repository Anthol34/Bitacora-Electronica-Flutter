import 'componente.dart';

/// Contrato abstracto de acceso a datos remotos para el inventario de componentes.
abstract class ComponenteRepository {
  /// Obtiene la lista completa de componentes ordenados alfabéticamente.
  Future<List<Componente>> getComponentes();

  /// Consulta un componente específico por su identificador [id].
  Future<Componente?> getComponenteById(int id);

  /// Registra un nuevo componente en el inventario y devuelve la fila creada.
  Future<Componente> createComponente(Componente componente);

  /// Actualiza un componente existente y devuelve su estado actualizado.
  Future<Componente> updateComponente(Componente componente);

  /// Elimina un componente por su identificador [id].
  Future<void> deleteComponente(int id);
}
