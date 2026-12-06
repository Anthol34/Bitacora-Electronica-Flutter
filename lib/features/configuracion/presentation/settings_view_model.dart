import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/settings_repository.dart';

/// ViewModel encargado de las preferencias de apariencia y accesibilidad visual.
class SettingsViewModel extends ChangeNotifier {
  SettingsViewModel({required this.repository});

  static const String defaultFontSizeLabel = 'Mediano';

  static const Map<String, double> fontScales = {
    'Pequeño': 0.9,
    'Mediano': 1.0,
    'Grande': 1.15,
  };

  static List<String> get availableFontSizes =>
      List.unmodifiable(fontScales.keys);

  final SettingsRepository repository;

  Future<void>? _inFlightLoad;
  bool _isDarkMode = false;
  String _fontSizeLabel = defaultFontSizeLabel;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isDisposed = false;

  bool get isDarkMode => _isDarkMode;
  String get fontSizeLabel => _fontSizeLabel;
  double get fontScale => fontScales[_fontSizeLabel] ?? 1.0;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Carga las preferencias guardadas evitando ejecuciones concurrentes.
  Future<void> loadSettings() {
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
      final results = await Future.wait<Object>([
        repository.getDarkMode(),
        repository.getFontSizeLabel(),
      ]);
      _isDarkMode = results[0] as bool;
      _fontSizeLabel = _normalizeLabel(results[1] as String);
    } catch (error) {
      _errorMessage = _mapErrorMessage(error);
    } finally {
      _isLoading = false;
      _safeNotifyListeners();
    }
  }

  /// Actualiza y persiste la preferencia de modo oscuro.
  Future<void> setDarkMode(bool value) async {
    if (_isDarkMode == value) return;
    final previous = _isDarkMode;
    _isDarkMode = value;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      await repository.setDarkMode(value);
    } catch (error) {
      _isDarkMode = previous;
      _errorMessage = _mapErrorMessage(error);
      _safeNotifyListeners();
    }
  }

  /// Actualiza y persiste la etiqueta y escala de tamaño de fuente.
  Future<void> setFontSize(String label) async {
    final normalized = _normalizeLabel(label);
    if (_fontSizeLabel == normalized) return;
    final previous = _fontSizeLabel;
    _fontSizeLabel = normalized;
    _errorMessage = null;
    _safeNotifyListeners();

    try {
      await repository.setFontSizeLabel(normalized);
    } catch (error) {
      _fontSizeLabel = previous;
      _errorMessage = _mapErrorMessage(error);
      _safeNotifyListeners();
    }
  }

  /// Limpia el último mensaje de error registrado.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    _safeNotifyListeners();
  }

  String _normalizeLabel(String label) {
    if (fontScales.containsKey(label)) {
      return label;
    }
    return defaultFontSizeLabel;
  }

  String _mapErrorMessage(Object error) {
    if (error is AppFailure) return error.message;
    return 'No se pudieron guardar o cargar las preferencias locales.';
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
