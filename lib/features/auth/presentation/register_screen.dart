import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/adaptive_layout.dart';
import 'auth_view_model.dart';

/// Pantalla adaptable de registro para nuevas cuentas de técnico.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({
    super.key,
    this.onRegisterSuccess,
    this.onNavigateToLogin,
  });

  final VoidCallback? onRegisterSuccess;
  final VoidCallback? onNavigateToLogin;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nombreController = TextEditingController();
  final TextEditingController _especialidadController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nombreController.dispose();
    _especialidadController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final AuthViewModel auth = context.read<AuthViewModel>();
    auth.clearError();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final bool ok = await auth.signUp(
      email: _emailController.text.trim(),
      password: _passwordController.text,
      nombre: _nombreController.text.trim(),
      especialidad: _especialidadController.text.trim(),
    );
    if (!mounted || !ok) return;

    if (widget.onRegisterSuccess != null) {
      widget.onRegisterSuccess!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/reparaciones');
  }

  void _openLogin() {
    context.read<AuthViewModel>().clearError();
    if (widget.onNavigateToLogin != null) {
      widget.onNavigateToLogin!();
      return;
    }
    GoRouter.maybeOf(context)?.go('/login');
  }

  String? _validateRequired(String? value, String label) {
    if ((value?.trim() ?? '').length < 2) {
      return 'Ingresa $label (mínimo 2 caracteres).';
    }
    return null;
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
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }
    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if ((value ?? '') != _passwordController.text) {
      return 'Las contraseñas no coinciden.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final AuthViewModel auth = context.watch<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de técnico'),
        leading: IconButton(
          tooltip: 'Volver a iniciar sesión',
          onPressed: auth.isLoading ? null : _openLogin,
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: AdaptiveLayout(
          compact: (BuildContext context) => AdaptiveCenteredContainer(
            maxWidth: 520,
            child: _buildFormCard(context, auth),
          ),
          medium: (BuildContext context) => AdaptiveTwoPane(
            primaryFlex: 5,
            secondaryFlex: 7,
            primary: const _RegisterInfoPane(),
            secondary: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _buildFormCard(context, auth),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormCard(BuildContext context, AuthViewModel auth) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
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
                  'Crear cuenta de técnico',
                  style: textTheme.headlineSmall,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Tu perfil quedará vinculado a las reparaciones y consumos registrados.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              if (hasError) ...[
                _RegisterErrorBanner(message: auth.errorMessage!),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _nombreController,
                enabled: !auth.isLoading,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(
                  labelText: 'Nombre completo',
                  hintText: 'Ej. Mario Soriano',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
                validator: (value) => _validateRequired(value, 'tu nombre'),
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _especialidadController,
                enabled: !auth.isLoading,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Especialidad técnica',
                  hintText: 'Ej. Microsoldadura SMD / Fuentes conmutadas',
                  prefixIcon: Icon(Icons.engineering_outlined),
                ),
                validator: (value) =>
                    _validateRequired(value, 'tu especialidad'),
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 14),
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
              const SizedBox(height: 14),
              TextFormField(
                controller: _passwordController,
                enabled: !auth.isLoading,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  hintText: 'Mínimo 6 caracteres',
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
              const SizedBox(height: 14),
              TextFormField(
                controller: _confirmPasswordController,
                enabled: !auth.isLoading,
                obscureText: _obscureConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: 'Confirmar contraseña',
                  prefixIcon: const Icon(Icons.lock_reset_rounded),
                  suffixIcon: IconButton(
                    tooltip: _obscureConfirmPassword
                        ? 'Mostrar confirmación de contraseña'
                        : 'Ocultar confirmación de contraseña',
                    onPressed: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: _validateConfirmPassword,
                onChanged: (_) => auth.clearError(),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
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
                    : const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  auth.isLoading ? 'Creando cuenta...' : 'Registrarme',
                ),
              ),
              const SizedBox(height: 12),
              Tooltip(
                message: 'Volver a la pantalla de inicio de sesión',
                child: TextButton(
                  onPressed: auth.isLoading ? null : _openLogin,
                  child: const Text('¿Ya tienes cuenta? Inicia sesión'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RegisterInfoPane extends StatelessWidget {
  const _RegisterInfoPane();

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
            Icon(
              Icons.precision_manufacturing_outlined,
              size: 44,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                AppConstants.appTitle,
                style: textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Cada técnico autenticado cuenta con acceso seguro mediante políticas RLS en Supabase y almacenamiento cifrado de credenciales.',
              style: textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.security_rounded, color: colorScheme.primary),
              title: const Text('Sesión protegida'),
              subtitle: const Text(
                'Tokens almacenados con cifrado local, nunca en texto plano.',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.sync_rounded, color: colorScheme.primary),
              title: const Text('Trazabilidad técnica'),
              subtitle: const Text(
                'Registra reparaciones, mediciones y consumo real de repuestos.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RegisterErrorBanner extends StatelessWidget {
  const _RegisterErrorBanner({required this.message});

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
