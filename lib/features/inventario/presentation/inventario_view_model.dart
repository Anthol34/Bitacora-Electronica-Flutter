import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/componente.dart';
import '../domain/componente_repository.dart';

/// ViewModel de presentación para el inventario de componentes del taller.
class InventarioViewModel extends ChangeNotifier {
  InventarioViewModel({required this.repository});

  static const String allCategoriaFilter = 'Todas';

  final ComponenteRepository repository;

  Future<void>? _inFlightLoad;
  List<Componente> _componentes = <Componente>[];
  String _selectedCategoria = allCategoriaFilter;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _isDisposed = false;

  List<Componente> get componentes => List.unmodifiable(_componentes);

  List<Componente> get filteredComponentes =>
      List.unmodifiable(_applyFilters());

  String get selectedCategoria => _selectedCategoria;
  String get searchQuery => _searchQuery;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isEmpty => _componentes.isEmpty;
  String? get errorMessage => _errorMessage;

  /// Carga el inventario completo evitando peticiones concurrentes duplicadas.
  Future<void> loadComponentes() {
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
      final items = await repository.getComponentes();
      _componentes = List<Componente>.from(items);
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Consulta un componente específico por [id] y actualiza el caché local.
  Future<Componente?> getComponenteById(int id) async {
    _errorMessage = null;
    try {
      final item = await repository.getComponenteById(id);
      if (item != null) {
        _upsertLocalComponente(item);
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

  /// Registra un nuevo componente en el inventario remoto.
  Future<bool> createComponente(Componente componente) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final created = await repository.createComponente(componente);
      _upsertLocalComponente(created);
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

  /// Actualiza los datos o stock de un componente existente.
  Future<bool> updateComponente(Componente componente) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final updated = await repository.updateComponente(componente);
      _upsertLocalComponente(updated);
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

  /// Elimina un componente por [id]. Retorna `true` si tuvo éxito.
  Future<bool> deleteComponente(int id) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      await repository.deleteComponente(id);
      _componentes = _componentes
          .where((componente) => componente.id != id)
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

  /// Filtra el inventario por categoría (`Todas` para mostrar todas).
  void setCategoriaFilter(String categoria) {
    final normalized = categoria.trim().isEmpty
        ? allCategoriaFilter
        : categoria;
    if (_selectedCategoria == normalized) return;
    _selectedCategoria = normalized;
    _safeNotifyListeners();
  }

  /// Actualiza el texto de búsqueda para filtrar componentes en memoria.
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

  List<Componente> _applyFilters() {
    final normalizedQuery = _searchQuery.trim().toLowerCase();
    final isAllCategory =
        _selectedCategoria == allCategoriaFilter ||
        _selectedCategoria == 'Todos' ||
        _selectedCategoria.isEmpty;

    return _componentes.where((componente) {
      final matchesCategory =
          isAllCategory || componente.categoria == _selectedCategoria;
      if (!matchesCategory) return false;
      if (normalizedQuery.isEmpty) return true;

      return componente.nombre.toLowerCase().contains(normalizedQuery) ||
          componente.categoria.toLowerCase().contains(normalizedQuery) ||
          componente.especificacionTecnica.toLowerCase().contains(
            normalizedQuery,
          ) ||
          componente.ubicacionTaller.toLowerCase().contains(normalizedQuery);
    }).toList();
  }

  void _upsertLocalComponente(Componente item) {
    final index = _componentes.indexWhere((c) => c.id == item.id);
    final updatedList = List<Componente>.from(_componentes);
    if (index >= 0) {
      updatedList[index] = item;
    } else {
      updatedList.add(item);
    }
    updatedList.sort(
      (a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()),
    );
    _componentes = updatedList;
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
