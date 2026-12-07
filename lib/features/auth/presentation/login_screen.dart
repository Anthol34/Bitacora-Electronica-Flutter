import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import 'auth_view_model.dart';

/// Pantalla adaptable de inicio de sesión para técnicos del taller.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLoginSuccess,
    this.onNavigateToRegister,
  });

  final VoidCallback? onLoginSuccess;
  final VoidCallback? onNavigateToRegister;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AuthViewModel auth = context.read<AuthViewModel>();
    auth.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bool ok = await auth.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted || !ok) return;

    if (widget.onLoginSuccess != null) {
      widget.onLoginSuccess!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/reparaciones');
  }

  void _openRegister() {
    context.read<AuthViewModel>().clearError();
    if (widget.onNavigateToRegister != null) {
      widget.onNavigateToRegister!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/register');
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Ingresa tu correo electrónico.';
    }
    final RegExp emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!emailRegex.hasMatch(email)) {
      return 'Ingresa un correo electrónico válido.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final String password = value ?? '';
    if (password.isEmpty) {
      return 'Ingresa tu contraseña.';
    }
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AuthViewModel auth = context.watch<AuthViewModel>();

    return Scaffold(
      body: SafeArea(
        child: AdaptiveLayout(
          compact: (BuildContext context) => AdaptiveCenteredContainer(
            maxWidth: 480,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _AuthBrandHeader(),
                const SizedBox(height: 20),
                _buildFormCard(context, auth),
              ],
            ),
          ),
          medium: (BuildContext context) => AdaptiveTwoPane(
            primaryFlex: 5,
            secondaryFlex: 6,
            primary: const _AuthShowcasePanel(
              title: AppConstants.appTitle,
              subtitle:
                  'Control técnico de órdenes de reparación, inventario de repuestos y consumo atómico en Supabase.',
            ),
            secondary: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: _buildFormCard(context, auth),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(BuildContext context, AuthViewModel auth) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final bool hasError =
        auth.errorMessage != null && auth.errorMessage!.trim().isNotEmpty;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Iniciar sesión',
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Accede con tu cuenta de técnico para gestionar el taller.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              if (hasError) ...[
                _AuthErrorBanner(message: auth.errorMessage!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _emailController,
                enabled: !auth.isLoading,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  hintText: 'tecnico@taller.ec',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                validator: _validateEmail,
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _passwordController,
                enabled: !auth.isLoading,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    onPressed: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: _validatePassword,
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 24),
              Semantics(
                button: true,
                label: 'Iniciar sesión en Bitácora Electrónica',
                child: FilledButton.icon(
                  onPressed: auth.isLoading ? null : _submit,
                  icon: auth.isLoading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.login_rounded),
                  label: Text(
                    auth.isLoading ? 'Verificando acceso...' : 'Iniciar sesión',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Tooltip(
                message: 'Ir al formulario de registro de nuevo técnico',
                child: OutlinedButton.icon(
                  onPressed: auth.isLoading ? null : _openRegister,
                  icon: const Icon(Icons.person_add_alt_1_outlined),
                  label: const Text('Crear cuenta de técnico'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthBrandHeader extends StatelessWidget {
  const _AuthBrandHeader();

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            Icons.memory_rounded,
            size: 38,
            color: colorScheme.onPrimaryContainer,
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          header: true,
          child: Text(
            AppConstants.appTitle,
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          AppConstants.appSubtitle,
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _AuthShowcasePanel extends StatelessWidget {
  const _AuthShowcasePanel({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Card(
      color: colorScheme.primaryContainer.withValues(alpha: 0.45),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.memory_rounded,
                size: 32,
                color: colorScheme.onPrimary,
              ),
            ),
            const SizedBox(height: 18),
            Semantics(
              header: true,
              child: Text(title, style: textTheme.headlineMedium),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            const _ShowcaseFeatureRow(
              icon: Icons.build_circle_outlined,
              label: 'Seguimiento completo de diagnóstico y estado',
            ),
            const SizedBox(height: 12),
            const _ShowcaseFeatureRow(
              icon: Icons.inventory_2_outlined,
              label: 'Stock en tiempo real por categoría y ubicación',
            ),
            const SizedBox(height: 12),
            const _ShowcaseFeatureRow(
              icon: Icons.verified_user_outlined,
              label: 'Sesión cifrada y persistencia remota en Supabase',
            ),
          ],
        ),
      ),
    );
  }
}

class _ShowcaseFeatureRow extends StatelessWidget {
  const _ShowcaseFeatureRow({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }
}

class _AuthErrorBanner extends StatelessWidget {
  const _AuthErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.error.withValues(alpha: 0.45),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.error_outline_rounded,
              color: colorScheme.onErrorContainer,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onErrorContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
