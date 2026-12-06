import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

/// ViewModel encargado del estado de autenticación y sesión del técnico.
///
/// Funciona también como `refreshListenable` de `GoRouter` para proteger
/// automáticamente las rutas privadas cuando cambia la sesión.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({
    required this.repository,
    bool autoInitialize = true,
  }) {
    _currentUser = repository.currentUser;
    _authSubscription = repository.authStateChanges.listen(
      _onAuthStateChanged,
      onError: (_) {},
    );
    if (autoInitialize) {
      unawaited(restoreSession());
    } else {
      _isInitializing = false;
    }
  }

  final AuthRepository repository;

  StreamSubscription<AuthUser?>? _authSubscription;
  Future<void>? _inFlightRestore;

  AuthUser? _currentUser;
  bool _isInitializing = true;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _onAuthStateChanged(AuthUser? user) {
    if (_currentUser == user) return;
    _currentUser = user;
    _safeNotifyListeners();
  }

  /// Restaura la sesión válida almacenada en `SecureLocalStorage` al arrancar.
  Future<void> restoreSession() {
    if (_inFlightRestore != null) return _inFlightRestore!;
    _inFlightRestore = _performRestore().whenComplete(() {
      _inFlightRestore = null;
    });
    return _inFlightRestore!;
  }

  Future<void> _performRestore() async {
    _isInitializing = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _currentUser = await repository.restoreSession();
    } on AppFailure catch (failure) {
      _currentUser = null;
      _errorMessage = failure.message;
    } catch (_) {
      _currentUser = null;
    } finally {
      _isInitializing = false;
      _safeNotifyListeners();
    }
  }

  /// Inicia sesión con correo y contraseña. Retorna `true` si fue exitoso.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _currentUser = await repository.signIn(
        email: email,
        password: password,
      );
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
      return false;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Registra una cuenta de técnico nueva. Retorna `true` si quedó autenticado.
  Future<bool> signUp({
    required String email,
    required String password,
    required String nombre,
    required String especialidad,
  }) async {
    if (_isLoading) return false;
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      _currentUser = await repository.signUp(
        email: email,
        password: password,
        nombre: nombre,
        especialidad: especialidad,
      );
      return true;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
      return false;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
      return false;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Cierra la sesión activa y limpia el usuario autenticado en memoria.
  Future<void> signOut() async {
    if (_isLoading) return;
    _isLoading = true;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      await repository.signOut();
      _currentUser = null;
    } on AppFailure catch (failure) {
      _errorMessage = failure.message;
    } catch (error) {
      _errorMessage = ExceptionMapper.map(error).message;
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Limpia el mensaje de error actual para reiniciar banners/formularios.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  void _safeNotifyListeners() {
    if (!_isDisposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    unawaited(_authSubscription?.cancel());
    super.dispose();
  }
}
