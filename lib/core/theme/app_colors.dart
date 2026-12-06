import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

/// Paleta oficial de Bitácora Electrónica basada en Verde Esmeralda (#00875A)
/// con pares de colores verificados para contraste WCAG AA (>= 4.5:1).
class AppColors {
  const AppColors._();

  // Marca principal (Verde Esmeralda)
  static const Color emerald = Color(0xFF00875A);
  static const Color emeraldDark = Color(0xFF005C3D);
  static const Color emeraldDeep = Color(0xFF003D28);
  static const Color emeraldSoft = Color(0xFFD1FAE5);
  static const Color emeraldLightAccent = Color(0xFF5CE0AE);
  static const Color emeraldDarkContainer = Color(0xFF064E3B);

  // Secundarios técnicos (Pizarra / Azul acero)
  static const Color slate = Color(0xFF334155);
  static const Color slateSoft = Color(0xFFE2E8F0);
  static const Color slateLight = Color(0xFF94A3B8);
  static const Color slateDarkContainer = Color(0xFF1E293B);

  // Terciario (Ámbar técnico para alertas e indicadores de taller)
  static const Color amber = Color(0xFF9A5B00);
  static const Color amberSoft = Color(0xFFFEF3C7);
  static const Color amberLight = Color(0xFFFCD34D);
  static const Color amberDarkContainer = Color(0xFF451A03);

  // Superficies modo claro
  static const Color lightBackground = Color(0xFFF6F9F7);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFEAF2EE);
  static const Color lightOutline = Color(0xFF5F7068);
  static const Color lightOutlineVariant = Color(0xFFC7D5CD);
  static const Color lightOnSurface = Color(0xFF101C16);
  static const Color lightOnSurfaceVariant = Color(0xFF3A4A42);

  // Superficies modo oscuro
  static const Color darkBackground = Color(0xFF0E1512);
  static const Color darkSurface = Color(0xFF141D19);
  static const Color darkSurfaceVariant = Color(0xFF1E2B24);
  static const Color darkOutline = Color(0xFF8AA094);
  static const Color darkOutlineVariant = Color(0xFF2E3F36);
  static const Color darkOnSurface = Color(0xFFEAF2ED);
  static const Color darkOnSurfaceVariant = Color(0xFFBBD0C4);

  // Semánticos
  static const Color errorLight = Color(0xFFB3261E);
  static const Color errorSoftLight = Color(0xFFFCE8E6);
  static const Color errorDark = Color(0xFFF2B8B5);
  static const Color errorContainerDark = Color(0xFF601410);

  static const Color successLight = Color(0xFF006E49);
  static const Color successDark = Color(0xFF6EE7B7);
  static const Color warningLight = Color(0xFF9A3412);
  static const Color warningDark = Color(0xFFFDBA74);

  static const ColorScheme lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: emerald,
    onPrimary: Colors.white,
    primaryContainer: emeraldSoft,
    onPrimaryContainer: emeraldDeep,
    secondary: slate,
    onSecondary: Colors.white,
    secondaryContainer: slateSoft,
    onSecondaryContainer: Color(0xFF0F172A),
    tertiary: amber,
    onTertiary: Colors.white,
    tertiaryContainer: amberSoft,
    onTertiaryContainer: Color(0xFF3E2200),
    error: errorLight,
    onError: Colors.white,
    errorContainer: errorSoftLight,
    onErrorContainer: Color(0xFF410E0B),
    surface: lightSurface,
    onSurface: lightOnSurface,
    surfaceContainerHighest: lightSurfaceVariant,
    onSurfaceVariant: lightOnSurfaceVariant,
    outline: lightOutline,
    outlineVariant: lightOutlineVariant,
    shadow: Color(0x1A000000),
    scrim: Color(0x66000000),
    inverseSurface: Color(0xFF24302A),
    onInverseSurface: Color(0xFFF0F7F3),
    inversePrimary: emeraldLightAccent,
  );

  static const ColorScheme darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: emeraldLightAccent,
    onPrimary: Color(0xFF003823),
    primaryContainer: emeraldDarkContainer,
    onPrimaryContainer: emeraldSoft,
    secondary: Color(0xFFCBD5E1),
    onSecondary: Color(0xFF0F172A),
    secondaryContainer: slateDarkContainer,
    onSecondaryContainer: slateSoft,
    tertiary: amberLight,
    onTertiary: Color(0xFF3B2100),
    tertiaryContainer: amberDarkContainer,
    onTertiaryContainer: amberSoft,
    error: errorDark,
    onError: Color(0xFF601410),
    errorContainer: errorContainerDark,
    onErrorContainer: errorSoftLight,
    surface: darkSurface,
    onSurface: darkOnSurface,
    surfaceContainerHighest: darkSurfaceVariant,
    onSurfaceVariant: darkOnSurfaceVariant,
    outline: darkOutline,
    outlineVariant: darkOutlineVariant,
    shadow: Color(0x66000000),
    scrim: Color(0x99000000),
    inverseSurface: Color(0xFFEAF2ED),
    onInverseSurface: Color(0xFF141D19),
    inversePrimary: emerald,
  );

  /// Devuelve el par de colores (fondo, texto/ícono, borde) con contraste WCAG AA
  /// para cada estado oficial de reparación.
  static StatusColorPair statusColors(String estado, Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;
    switch (estado) {
      case 'Pendiente':
        return isDark
            ? const StatusColorPair(
                background: Color(0xFF3B2D06),
                foreground: Color(0xFFFDE68A),
                border: Color(0xFF854D0E),
              )
            : const StatusColorPair(
                background: Color(0xFFFEF3C7),
                foreground: Color(0xFF78350F),
                border: Color(0xFFD97706),
              );
      case 'En Diagnóstico':
        return isDark
            ? const StatusColorPair(
                background: Color(0xFF172554),
                foreground: Color(0xFFBFDBFE),
                border: Color(0xFF2563EB),
              )
            : const StatusColorPair(
                background: Color(0xFFDBEAFE),
                foreground: Color(0xFF1E3A8A),
                border: Color(0xFF3B82F6),
              );
      case 'Esperando pieza':
        return isDark
            ? const StatusColorPair(
                background: Color(0xFF431407),
                foreground: Color(0xFFFED7AA),
                border: Color(0xFFEA580C),
              )
            : const StatusColorPair(
                background: Color(0xFFFFEDD5),
                foreground: Color(0xFF9A3412),
                border: Color(0xFFF97316),
              );
      case 'Terminado':
        return isDark
            ? const StatusColorPair(
                background: Color(0xFF064E3B),
                foreground: Color(0xFFA7F3D0),
                border: Color(0xFF10B981),
              )
            : const StatusColorPair(
                background: Color(0xFFD1FAE5),
                foreground: Color(0xFF064E3B),
                border: Color(0xFF059669),
              );
      default:
        assert(
          AppConstants.estadosReparacion.contains(estado) || estado.isNotEmpty,
          'Estado de reparación inesperado',
        );
        return isDark
            ? const StatusColorPair(
                background: darkSurfaceVariant,
                foreground: darkOnSurface,
                border: darkOutline,
              )
            : const StatusColorPair(
                background: slateSoft,
                foreground: Color(0xFF0F172A),
                border: slateLight,
              );
    }
  }
}

/// Par accesible de colores para etiquetas y badges de estado.
class StatusColorPair {
  const StatusColorPair({
    required this.background,
    required this.foreground,
    required this.border,
  });

  final Color background;
  final Color foreground;
  final Color border;
}
