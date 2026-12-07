import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/data/supabase_auth_repository.dart';
import '../features/auth/data/supabase_auth_service.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/auth/presentation/auth_view_model.dart';
import '../features/configuracion/data/shared_prefs_settings_repository.dart';
import '../features/configuracion/domain/settings_repository.dart';
import '../features/configuracion/presentation/settings_view_model.dart';
import '../features/inventario/data/supabase_componente_repository.dart';
import '../features/inventario/data/supabase_componente_service.dart';
import '../features/inventario/domain/componente_repository.dart';
import '../features/inventario/presentation/inventario_view_model.dart';
import '../features/reparaciones/data/supabase_reparacion_repository.dart';
import '../features/reparaciones/data/supabase_reparacion_service.dart';
import '../features/reparaciones/domain/reparacion_repository.dart';
import '../features/reparaciones/presentation/reparaciones_view_model.dart';
import '../features/transacciones/data/supabase_transaccion_repository.dart';
import '../features/transacciones/data/supabase_transaccion_service.dart';
import '../features/transacciones/domain/registrar_consumo_use_case.dart';
import '../features/transacciones/domain/transaccion_repository.dart';
import '../features/transacciones/presentation/transacciones_view_model.dart';
import 'router.dart';

/// Widget raíz de Bitácora Electrónica con inyección de dependencias mediante
/// [MultiProvider], tema Material 3 dinámico y navegación protegida con `go_router`.
class BitacoraApp extends StatelessWidget {
  const BitacoraApp({
    super.key,
    this.initializationError,
    this.authRepository,
    this.reparacionRepository,
    this.componenteRepository,
    this.transaccionRepository,
    this.settingsRepository,
    this.autoRestoreAuth = true,
    this.initialLocation = AppRoutes.splash,
  });

  final String? initializationError;
  final AuthRepository? authRepository;
  final ReparacionRepository? reparacionRepository;
  final ComponenteRepository? componenteRepository;
  final TransaccionRepository? transaccionRepository;
  final SettingsRepository? settingsRepository;
  final bool autoRestoreAuth;
  final String initialLocation;

  @override
  Widget build(BuildContext context) {
    if (initializationError != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: AppConstants.appTitle,
        theme: BitacoraTheme.light(),
        darkTheme: BitacoraTheme.dark(),
        home: _ConfigurationErrorScreen(message: initializationError!),
      );
    }

    return MultiProvider(
      providers: [
        // Servicios remotos (solo se instancian si no se inyectaron repositorios de prueba)
        if (authRepository == null)
          Provider<SupabaseAuthService>(
            create: (_) => SupabaseAuthService(),
          ),
        if (reparacionRepository == null)
          Provider<SupabaseReparacionService>(
            create: (_) => SupabaseReparacionService(),
          ),
        if (componenteRepository == null)
          Provider<SupabaseComponenteService>(
            create: (_) => SupabaseComponenteService(),
          ),
        if (transaccionRepository == null)
          Provider<SupabaseTransaccionService>(
            create: (_) => SupabaseTransaccionService(),
          ),

        // Contratos de repositorio
        Provider<AuthRepository>(
          create: (context) =>
              authRepository ??
              SupabaseAuthRepository(
                authService: context.read<SupabaseAuthService>(),
              ),
        ),
        Provider<ReparacionRepository>(
          create: (context) =>
              reparacionRepository ??
              SupabaseReparacionRepository(
                context.read<SupabaseReparacionService>(),
              ),
        ),
        Provider<ComponenteRepository>(
          create: (context) =>
              componenteRepository ??
              SupabaseComponenteRepository(
                context.read<SupabaseComponenteService>(),
              ),
        ),
        Provider<TransaccionRepository>(
          create: (context) =>
              transaccionRepository ??
              SupabaseTransaccionRepository(
                context.read<SupabaseTransaccionService>(),
              ),
        ),
        Provider<SettingsRepository>(
          create: (_) =>
              settingsRepository ?? SharedPrefsSettingsRepository(),
        ),

        // Caso de uso de dominio
        Provider<RegistrarConsumoUseCase>(
          create: (context) =>
              RegistrarConsumoUseCase(context.read<TransaccionRepository>()),
        ),

        // ViewModels (ChangeNotifier)
        ChangeNotifierProvider<SettingsViewModel>(
          create: (context) {
            final vm = SettingsViewModel(
              repository: context.read<SettingsRepository>(),
            );
            unawaited(vm.loadSettings());
            return vm;
          },
        ),
        ChangeNotifierProvider<AuthViewModel>(
          create: (context) => AuthViewModel(
            repository: context.read<AuthRepository>(),
            autoInitialize: autoRestoreAuth,
          ),
        ),
        ChangeNotifierProvider<ReparacionesViewModel>(
          create: (context) => ReparacionesViewModel(
            repository: context.read<ReparacionRepository>(),
          ),
        ),
        ChangeNotifierProvider<InventarioViewModel>(
          create: (context) => InventarioViewModel(
            repository: context.read<ComponenteRepository>(),
          ),
        ),
        ChangeNotifierProvider<TransaccionesViewModel>(
          create: (context) {
            final inventarioVm = context.read<InventarioViewModel>();
            return TransaccionesViewModel(
              repository: context.read<TransaccionRepository>(),
              registrarConsumoUseCase: context.read<RegistrarConsumoUseCase>(),
              onStockChanged: inventarioVm.loadComponentes,
            );
          },
        ),
      ],
      child: _BitacoraRouterView(initialLocation: initialLocation),
    );
  }
}

class _BitacoraRouterView extends StatefulWidget {
  const _BitacoraRouterView({required this.initialLocation});

  final String initialLocation;

  @override
  State<_BitacoraRouterView> createState() => _BitacoraRouterViewState();
}

class _BitacoraRouterViewState extends State<_BitacoraRouterView> {
  late final AuthViewModel _authViewModel;
  late final GoRouter _router;
  String? _lastAuthenticatedUserId;

  @override
  void initState() {
    super.initState();
    _authViewModel = context.read<AuthViewModel>();
    _lastAuthenticatedUserId = _authViewModel.currentUser?.id;
    _authViewModel.addListener(_onAuthChanged);
    _router = createAppRouter(
      _authViewModel,
      initialLocation: widget.initialLocation,
    );
  }

  void _onAuthChanged() {
    final currentUserId = _authViewModel.currentUser?.id;
    if (currentUserId != null && currentUserId != _lastAuthenticatedUserId) {
      _lastAuthenticatedUserId = currentUserId;
      unawaited(context.read<ReparacionesViewModel>().loadReparaciones());
      unawaited(context.read<InventarioViewModel>().loadComponentes());
      unawaited(context.read<TransaccionesViewModel>().loadConsumos());
    } else if (currentUserId == null) {
      _lastAuthenticatedUserId = null;
    }
  }

  @override
  void dispose() {
    _authViewModel.removeListener(_onAuthChanged);
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsViewModel>();

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: AppConstants.appTitle,
      theme: BitacoraTheme.light(fontScale: settings.fontScale),
      darkTheme: BitacoraTheme.dark(fontScale: settings.fontScale),
      themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      routerConfig: _router,
    );
  }
}

class _ConfigurationErrorScreen extends StatelessWidget {
  const _ConfigurationErrorScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.settings_suggest_outlined,
                  size: 64,
                  color: colorScheme.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'Configuración remota requerida',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'flutter run \\\n'
                    '  --dart-define=SUPABASE_URL=https://TU-PROYECTO.supabase.co \\\n'
                    '  --dart-define=SUPABASE_ANON_KEY=TU_CLAVE_PUBLICA',
                    style: textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
