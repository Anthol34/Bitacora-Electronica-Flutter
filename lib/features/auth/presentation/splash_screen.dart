import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import 'auth_view_model.dart';

/// Pantalla inicial de verificación de sesión segura del técnico.
class SplashScreen extends StatelessWidget {
  const SplashScreen({
    super.key,
    this.onNavigateToLogin,
    this.onNavigateToHome,
  });

  final VoidCallback? onNavigateToLogin;
  final VoidCallback? onNavigateToHome;

  void _goToLogin(BuildContext context) {
    if (onNavigateToLogin != null) {
      onNavigateToLogin!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/login');
  }

  void _goToHome(BuildContext context) {
    if (onNavigateToHome != null) {
      onNavigateToHome!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/reparaciones');
  }

  @override
  Widget build(BuildContext context) {
    final AuthViewModel auth = context.watch<AuthViewModel>();
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final bool hasError =
        auth.errorMessage != null && auth.errorMessage!.trim().isNotEmpty;

    return Scaffold(
      body: SafeArea(
        child: AdaptiveCenteredContainer(
          maxWidth: 460,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  image: true,
                  label: 'Logotipo de ${AppConstants.appTitle}',
                  child: Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: colorScheme.primary.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Icon(
                      Icons.memory_rounded,
                      size: 48,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Semantics(
                  header: true,
                  child: Text(
                    AppConstants.appTitle,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  AppConstants.appSubtitle,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 32),
                if (auth.isInitializing) ...[
                  Semantics(
                    liveRegion: true,
                    label: 'Verificando sesión segura del técnico',
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          'Verificando sesión segura...',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (hasError) ...[
                  Semantics(
                    liveRegion: true,
                    child: Card(
                      color: colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.gpp_maybe_outlined,
                              color: colorScheme.onErrorContainer,
                              size: 32,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              auth.errorMessage!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onErrorContainer,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              alignment: WrapAlignment.center,
                              children: [
                                Tooltip(
                                  message: 'Reintentar restauración de sesión',
                                  child: FilledButton.icon(
                                    onPressed: () =>
                                        context.read<AuthViewModel>().restoreSession(),
                                    icon: const Icon(Icons.refresh_rounded),
                                    label: const Text('Reintentar'),
                                  ),
                                ),
                                Tooltip(
                                  message: 'Ir a la pantalla de inicio de sesión',
                                  child: OutlinedButton(
                                    onPressed: () => _goToLogin(context),
                                    child: const Text('Iniciar sesión'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Tooltip(
                    message: auth.isAuthenticated
                        ? 'Ir al panel principal del taller'
                        : 'Ir al inicio de sesión',
                    child: FilledButton.icon(
                      onPressed: () => auth.isAuthenticated
                          ? _goToHome(context)
                          : _goToLogin(context),
                      icon: Icon(
                        auth.isAuthenticated
                            ? Icons.arrow_forward_rounded
                            : Icons.login_rounded,
                      ),
                      label: Text(
                        auth.isAuthenticated
                            ? 'Continuar al taller'
                            : 'Ir a iniciar sesión',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
