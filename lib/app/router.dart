import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/presentation/auth_view_model.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/auth/presentation/splash_screen.dart';
import '../features/configuracion/presentation/configuracion_screen.dart';
import '../features/inventario/presentation/componente_form_screen.dart';
import '../features/inventario/presentation/inventario_screen.dart';
import '../features/reparaciones/presentation/reparacion_detail_screen.dart';
import '../features/reparaciones/presentation/reparacion_form_screen.dart';
import '../features/reparaciones/presentation/reparaciones_screen.dart';
import '../features/transacciones/presentation/asignar_componente_screen.dart';
import '../features/transacciones/presentation/transacciones_screen.dart';
import 'app_shell.dart';

/// Constantes de rutas de la aplicación para navegación consistente con `go_router`.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';

  static const String reparaciones = '/reparaciones';
  static const String reparacionNueva = '/reparaciones/nueva';
  static const String inventario = '/inventario';
  static const String inventarioNuevo = '/inventario/nuevo';
  static const String transacciones = '/transacciones';
  static const String transaccionNueva = '/transacciones/nueva';
  static const String configuracion = '/configuracion';

  static String reparacionDetail(int id) => '/reparaciones/$id';
  static String reparacionEditar(int id) => '/reparaciones/$id/editar';
  static String componenteEditar(int id) => '/inventario/$id/editar';
  static String asignarComponente({int? reparacionId}) => reparacionId == null
      ? transaccionNueva
      : '$transaccionNueva?reparacionId=$reparacionId';
}

/// Construye el grafo de navegación de `go_router` protegido por [AuthViewModel].
GoRouter createAppRouter(
  AuthViewModel authViewModel, {
  String initialLocation = AppRoutes.splash,
}) {
  final rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: authViewModel,
    redirect: (BuildContext context, GoRouterState state) {
      final location = state.matchedLocation;
      final isSplash = location == AppRoutes.splash;
      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.register;

      if (authViewModel.isInitializing) {
        return isSplash ? null : AppRoutes.splash;
      }

      if (!authViewModel.isAuthenticated) {
        if (isAuthRoute) return null;
        return AppRoutes.login;
      }

      if (isSplash || isAuthRoute || location == '/') {
        return AppRoutes.reparaciones;
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return AppShell.fromGoRouter(navigationShell: navigationShell);
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.reparaciones,
                name: 'reparaciones',
                builder: (context, state) => const ReparacionesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.inventario,
                name: 'inventario',
                builder: (context, state) => const InventarioScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.transacciones,
                name: 'transacciones',
                builder: (context, state) {
                  final reparacionId = int.tryParse(
                    state.uri.queryParameters['reparacionId'] ?? '',
                  );
                  return TransaccionesScreen(initialReparacionId: reparacionId);
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.configuracion,
                name: 'configuracion',
                builder: (context, state) => const ConfiguracionScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.reparacionNueva,
        name: 'reparacion-nueva',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ReparacionFormScreen(),
      ),
      GoRoute(
        path: '/reparaciones/:id',
        name: 'reparacion-detalle',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const _InvalidRouteScreen(
              message: 'El identificador de la reparación no es válido.',
            );
          }
          return ReparacionDetailScreen(reparacionId: id);
        },
      ),
      GoRoute(
        path: '/reparaciones/:id/editar',
        name: 'reparacion-editar',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const _InvalidRouteScreen(
              message: 'El identificador de la reparación a editar no es válido.',
            );
          }
          return ReparacionFormScreen(reparacionId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.inventarioNuevo,
        name: 'inventario-nuevo',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) => const ComponenteFormScreen(),
      ),
      GoRoute(
        path: '/inventario/:id/editar',
        name: 'inventario-editar',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) {
            return const _InvalidRouteScreen(
              message: 'El identificador del componente a editar no es válido.',
            );
          }
          return ComponenteFormScreen(componenteId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.transaccionNueva,
        name: 'transaccion-nueva',
        parentNavigatorKey: rootNavigatorKey,
        builder: (context, state) {
          final reparacionId = int.tryParse(
            state.uri.queryParameters['reparacionId'] ?? '',
          );
          return AsignarComponenteScreen(initialReparacionId: reparacionId);
        },
      ),
    ],
    errorBuilder: (context, state) => const _InvalidRouteScreen(
      message: 'La ruta solicitada no existe en Bitácora Electrónica.',
    ),
  );
}

class _InvalidRouteScreen extends StatelessWidget {
  const _InvalidRouteScreen({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ruta no encontrada')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.route_outlined,
                size: 56,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => context.go(AppRoutes.reparaciones),
                icon: const Icon(Icons.home_outlined),
                label: const Text('Volver al inicio'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
