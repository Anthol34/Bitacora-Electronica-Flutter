import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/reparacion.dart';
import '../domain/reparacion_repository.dart';

/// ViewModel de presentación para gestionar el listado y ciclo de reparaciones.
class ReparacionesViewModel extends ChangeNotifier {
  ReparacionesViewModel({required this.repository});

  static const String allEstadoFilter = 'Todos';

  final ReparacionRepository repository;

  Future<void>? _inFlightLoad;
  List<Reparacion> _reparaciones = <Reparacion>[];
  String _selectedEstado = allEstadoFilter;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _isDisposed = false;

  List<Reparacion> get reparaciones => List.unmodifiable(_reparaciones);

  List<Reparacion> get filteredReparaciones =>
      List.unmodifiable(_applyFilters());

  String get selectedEstado => _selectedEstado;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isEmpty => _reparaciones.isEmpty;
  String? get errorMessage => _errorMessage;

  /// Carga todas las reparaciones desde el repositorio evitando peticiones duplicadas.
  Future<void> loadReparaciones() {
    if (_inFlightLoad != null) return _inFlightLoad!;
    _inFlightLoad = _performLoad().whenComplete(() {
      _inFlightLoad = null;
    });
    return _inFlightLoad!;
  }

  Future<void> _performLoad() async {
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final items = await repository.getReparaciones();
      _reparaciones = List<Reparacion>.from(items);
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Consulta una reparación específica por [id] y sincroniza el caché en memoria.
  Future<Reparacion?> getReparacionById(int id) async {
    _errorMessage = null;
    try {
      final item = await repository.getReparacionById(id);
      if (item != null) {
        _upsertLocalReparacion(item);
        _safeNotifyListeners();
      }
      return item;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      _safeNotifyListeners();
      return null;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
      _safeNotifyListeners();
      return null;
    }
  }

  /// Crea una nueva reparación en el servidor remoto. Retorna `true` si tuvo éxito.
  Future<bool> createReparacion(Reparacion reparacion) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final created = await repository.createReparacion(reparacion);
      _reparaciones = <Reparacion>[created, ..._reparaciones];
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
      return false;
    } finally {
      _isSaving = false;
      _safeNotifyListeners();
    }
  }

  /// Actualiza una reparación existente. Retorna `true` si tuvo éxito.
  Future<bool> updateReparacion(Reparacion reparacion) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final updated = await repository.updateReparacion(reparacion);
      _upsertLocalReparacion(updated);
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
      return false;
    } finally {
      _isSaving = false;
      _safeNotifyListeners();
    }
  }

  /// Elimina la reparación identificada por [id]. Retorna `true` si tuvo éxito.
  Future<bool> deleteReparacion(int id) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      await repository.deleteReparacion(id);
      _reparaciones = _reparaciones
          .where((reparacion) => reparacion.id != id)
          .toList();
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
      return false;
    } finally {
      _isSaving = false;
      _safeNotifyListeners();
    }
  }

  /// Filtra el listado por estado (`Todos` para mostrar todas).
  void setEstadoFilter(String estado) {
    final normalized = estado.trim().isEmpty ? allEstadoFilter : estado;
    if (_selectedEstado == normalized) return;
    _selectedEstado = normalized;
    _safeNotifyListeners();
  }

  /// Actualiza el texto de búsqueda para filtrar el listado en memoria.
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    _safeNotifyListeners();
  }

  /// Limpia el último mensaje de error registrado.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  List<Reparacion> _applyFilters() {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    return _reparaciones.where((reparacion) {
      final matchesEstado =
          _selectedEstado == allEstadoFilter ||
          reparacion.estado == _selectedEstado;
      if (!matchesEstado) return false;
      if (normalizedQuery.isEmpty) return true;

      return reparacion.equipo.toLowerCase().contains(normalizedQuery) ||
          reparacion.marcaModelo.toLowerCase().contains(normalizedQuery) ||
          reparacion.fallaReportada.toLowerCase().contains(normalizedQuery) ||
          reparacion.diagnostico.toLowerCase().contains(normalizedQuery) ||
          reparacion.estado.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  void _upsertLocalReparacion(Reparacion item) {
    final index = _reparaciones.indexWhere((r) => r.id == item.id);
    if (index >= 0) {
      final updatedList = List<Reparacion>.from(_reparaciones);
      updatedList[index] = item;
      _reparaciones = updatedList;
    } else {
      _reparaciones = <Reparacion>[item, ..._reparaciones];
    }
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
