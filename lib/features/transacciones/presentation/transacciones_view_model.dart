import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../../inventario/domain/componente.dart';
import '../../reparaciones/domain/reparacion.dart';
import '../domain/consumo_componente.dart';
import '../domain/registrar_consumo_use_case.dart';
import '../domain/transaccion_repository.dart';

/// ViewModel de presentación para gestionar consumos de componentes y su impacto en stock.
class TransaccionesViewModel extends ChangeNotifier {
  TransaccionesViewModel({
    required this.repository,
    required this.registrarConsumoUseCase,
    this.onStockChanged,
  });

  final TransaccionRepository repository;
  final RegistrarConsumoUseCase registrarConsumoUseCase;

  /// Callback opcional para recargar el inventario tras registrar o eliminar consumos.
  final FutureOr<void> Function()? onStockChanged;

  Future<void>? _inFlightLoad;
  int? _inFlightReparacionId;
  int _loadToken = 0;

  List<ConsumoComponente> _consumos = <ConsumoComponente>[];
  int? _activeReparacionId;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  bool _isDisposed = false;

  List<ConsumoComponente> get consumos => List.unmodifiable(_consumos);
  int? get activeReparacionId => _activeReparacionId;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get isEmpty => _consumos.isEmpty;
  String? get errorMessage => _errorMessage;

  /// Devuelve los consumos cargados en memoria asociados a [reparacionId].
  List<ConsumoComponente> consumosForReparacion(int reparacionId) {
    return List.unmodifiable(
      _consumos.where((consumo) => consumo.reparacionId == reparacionId),
    );
  }

  /// Carga los consumos registrados, opcionalmente filtrados por [reparacionId].
  Future<void> loadConsumos({int? reparacionId}) {
    if (_inFlightLoad != null && _inFlightReparacionId == reparacionId) {
      return _inFlightLoad!;
    }

    final int requestToken = ++_loadToken;
    _inFlightReparacionId = reparacionId;
    final future = _performLoad(
      reparacionId: reparacionId,
      requestToken: requestToken,
    );
    _inFlightLoad = future.whenComplete(() {
      if (_loadToken == requestToken) {
        _inFlightLoad = null;
        _inFlightReparacionId = null;
      }
    });
    return _inFlightLoad!;
  }

  Future<void> _performLoad({
    required int? reparacionId,
    required int requestToken,
  }) async {
    _activeReparacionId = reparacionId;
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final items = await repository.getConsumos(reparacionId: reparacionId);
      if (requestToken != _loadToken) return;
      _consumos = List<ConsumoComponente>.from(items);
    } on AppFailure catch (failure) {
      if (requestToken != _loadToken) return;
      _errorMessage = failure.message;
    } catch (error) {
      if (requestToken != _loadToken) return;
      _errorMessage = ExceptionMapper.map(error).message;
    } finally {
      if (requestToken == _loadToken) {
        _isLoading = false;
        _safeNotifyListeners();
      }
    }
  }

  /// Registra el consumo de un componente y solicita la recarga del stock.
  Future<bool> registrarConsumo({
    required Reparacion reparacion,
    required Componente componente,
    required int cantidad,
    String notas = '',
  }) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      final created = await registrarConsumoUseCase(
        reparacion: reparacion,
        componente: componente,
        cantidad: cantidad,
        notas: notas,
      );
      if (_activeReparacionId == null ||
          _activeReparacionId == created.reparacionId) {
        _consumos = <ConsumoComponente>[created, ..._consumos];
      }
      await _notifyStockChanged();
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

  /// Elimina un consumo existente y solicita la recarga del stock restaurado.
  Future<bool> eliminarConsumo(int consumoId) async {
    if (_isSaving) return false;
    _isSaving = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      await repository.eliminarConsumo(consumoId);
      _consumos = _consumos
          .where((consumo) => consumo.id != consumoId)
          .toList();
      await _notifyStockChanged();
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

  /// Limpia el último mensaje de error registrado.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  Future<void> _notifyStockChanged() async {
    final callback = onStockChanged;
    if (callback == null) return;
    try {
      await callback();
    } catch (_) {
      // La transacción principal ya fue confirmada en el servidor.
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
