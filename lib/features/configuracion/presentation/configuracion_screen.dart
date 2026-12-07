import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/adaptive_layout.dart';
import '../../auth/domain/auth_user.dart';
import '../../auth/presentation/auth_view_model.dart';
import 'settings_view_model.dart';

/// Pantalla adaptable de configuración visual, accesibilidad y cierre de sesión.
class ConfiguracionScreen extends StatelessWidget {
  const ConfiguracionScreen({
    super.key,
    this.onSignedOut,
  });

  final VoidCallback? onSignedOut;

  Future<void> _confirmSignOut(BuildContext context) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Cerrar sesión'),
          content: const Text(
            '¿Deseas cerrar la sesión activa del técnico en este dispositivo?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Cerrar sesión'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    await context.read<AuthViewModel>().signOut();
    if (!context.mounted) return;

    if (onSignedOut != null) {
      onSignedOut!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final SettingsViewModel settings = context.watch<SettingsViewModel>();
    final AuthUser? user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configuración y accesibilidad'),
      ),
      body: SafeArea(
        child: AdaptiveLayout(
          compact: (BuildContext context) => AdaptiveCenteredContainer(
            maxWidth: 640,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (settings.errorMessage != null) ...[
                  _SettingsErrorBanner(
                    message: settings.errorMessage!,
                    onRetry: () => context.read<SettingsViewModel>().loadSettings(),
                  ),
                  const SizedBox(height: 16),
                ],
                _TechnicianProfileCard(
                  user: user,
                  isBusy: auth.isLoading,
                  onSignOut: () => _confirmSignOut(context),
                ),
                const SizedBox(height: 16),
                _AppearanceAccessibilityCard(settings: settings),
              ],
            ),
          ),
          medium: (BuildContext context) => AdaptiveTwoPane(
            primaryFlex: 5,
            secondaryFlex: 6,
            primary: _TechnicianProfileCard(
              user: user,
              isBusy: auth.isLoading,
              onSignOut: () => _confirmSignOut(context),
            ),
            secondary: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (settings.errorMessage != null) ...[
                  _SettingsErrorBanner(
                    message: settings.errorMessage!,
                    onRetry: () => context.read<SettingsViewModel>().loadSettings(),
                  ),
                  const SizedBox(height: 16),
                ],
                _AppearanceAccessibilityCard(settings: settings),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TechnicianProfileCard extends StatelessWidget {
  const _TechnicianProfileCard({
    required this.user,
    required this.isBusy,
    required this.onSignOut,
  });

  final AuthUser? user;
  final bool isBusy;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String displayName = user?.displayName ?? 'Técnico autenticado';
    final String email = user?.email ?? 'Sin correo disponible';
    final String especialidad = user?.especialidad.trim() ?? '';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  child: const Icon(Icons.engineering_rounded, size: 28),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          displayName,
                          style: textTheme.titleLarge,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (especialidad.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Chip(
                          avatar: Icon(
                            Icons.verified_outlined,
                            size: 16,
                            color: colorScheme.primary,
                          ),
                          label: Text(especialidad),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.cloud_done_outlined,
                  size: 20,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Datos sincronizados 100 % en Supabase. Las credenciales de sesión se almacenan cifradas en el dispositivo.',
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Tooltip(
              message: 'Cerrar la sesión actual del técnico',
              child: OutlinedButton.icon(
                onPressed: isBusy ? null : onSignOut,
                style: OutlinedButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  side: BorderSide(color: colorScheme.error),
                ),
                icon: isBusy
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colorScheme.error,
                        ),
                      )
                    : const Icon(Icons.logout_rounded),
                label: Text(isBusy ? 'Cerrando sesión...' : 'Cerrar sesión'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceAccessibilityCard extends StatelessWidget {
  const _AppearanceAccessibilityCard({required this.settings});

  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Apariencia y accesibilidad',
                style: textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Personaliza el contraste visual y la escala tipográfica para lectura cómoda en el taller.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Semantics(
              toggled: settings.isDarkMode,
              label: 'Activar o desactivar modo oscuro',
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                  settings.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: colorScheme.primary,
                ),
                title: const Text('Modo oscuro'),
                subtitle: Text(
                  settings.isDarkMode
                      ? 'Tema oscuro activo para entornos con poca luz'
                      : 'Tema claro esmeralda de alto contraste',
                ),
                value: settings.isDarkMode,
                onChanged: settings.isLoading
                    ? null
                    : (bool value) =>
                        context.read<SettingsViewModel>().setDarkMode(value),
              ),
            ),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                'Tamaño de fuente',
                style: textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Escala actual: ${settings.fontSizeLabel} (${(settings.fontScale * 100).round()}%)',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Semantics(
              label: 'Selector de tamaño de fuente',
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final String label in SettingsViewModel.availableFontSizes)
                    Tooltip(
                      message: 'Aplicar tamaño de fuente $label',
                      child: ChoiceChip(
                        label: Text(label),
                        selected: settings.fontSizeLabel == label,
                        onSelected: settings.isLoading
                            ? null
                            : (bool selected) {
                                if (selected) {
                                  context
                                      .read<SettingsViewModel>()
                                      .setFontSize(label);
                                }
                              },
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Vista previa de lectura',
                    style: textTheme.labelMedium?.copyWith(
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Osciloscopio Tektronix TDS2024C — Revisión de etapa de alimentación a 5.0 V.',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsErrorBanner extends StatelessWidget {
  const _SettingsErrorBanner({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      child: Card(
        color: colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                Icons.error_outline_rounded,
                color: colorScheme.onErrorContainer,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                child: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
