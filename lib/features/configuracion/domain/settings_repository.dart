/// Contrato de acceso a preferencias locales de apariencia de la aplicación.
///
/// Almacena únicamente preferencias visuales (tema oscuro y tamaño de fuente);
/// nunca persiste tokens de sesión ni datos de negocio.
abstract class SettingsRepository {
  /// Indica si el tema oscuro está activado.
  Future<bool> getDarkMode();

  /// Guarda la preferencia de tema oscuro.
  Future<void> setDarkMode(bool value);

  /// Obtiene la etiqueta del tamaño de fuente (`Pequeño`, `Mediano`, `Grande`).
  Future<String> getFontSizeLabel();

  /// Guarda la etiqueta del tamaño de fuente seleccionado.
  Future<void> setFontSizeLabel(String label);
}
