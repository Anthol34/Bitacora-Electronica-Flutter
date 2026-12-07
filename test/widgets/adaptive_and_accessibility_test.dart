import 'package:bitacora_electronica_flutter/app/app_shell.dart';
import 'package:bitacora_electronica_flutter/core/constants/app_constants.dart';
import 'package:bitacora_electronica_flutter/core/theme/app_theme.dart';
import 'package:bitacora_electronica_flutter/core/widgets/adaptive_layout.dart';
import 'package:bitacora_electronica_flutter/core/widgets/async_state_view.dart';
import 'package:bitacora_electronica_flutter/core/widgets/status_badge.dart';
import 'package:bitacora_electronica_flutter/features/auth/domain/auth_repository.dart';
import 'package:bitacora_electronica_flutter/features/auth/domain/auth_user.dart';
import 'package:bitacora_electronica_flutter/features/auth/presentation/auth_view_model.dart';
import 'package:bitacora_electronica_flutter/features/auth/presentation/login_screen.dart';
import 'package:bitacora_electronica_flutter/features/auth/presentation/register_screen.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/domain/settings_repository.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/presentation/configuracion_screen.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/presentation/settings_view_model.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente_repository.dart';
import 'package:bitacora_electronica_flutter/features/inventario/presentation/inventario_screen.dart';
import 'package:bitacora_electronica_flutter/features/inventario/presentation/inventario_view_model.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion_repository.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/presentation/reparacion_detail_screen.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/presentation/reparaciones_screen.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/presentation/reparaciones_view_model.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/consumo_componente.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/registrar_consumo_use_case.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/transaccion_repository.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/presentation/asignar_componente_screen.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/presentation/transacciones_screen.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/presentation/transacciones_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockReparacionRepository extends Mock implements ReparacionRepository {}

class _MockComponenteRepository extends Mock implements ComponenteRepository {}

class _MockTransaccionRepository extends Mock
    implements TransaccionRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

final List<Reparacion> _sampleReparaciones = <Reparacion>[
  Reparacion(
    id: 101,
    equipo: 'Osciloscopio Digital',
    marcaModelo: 'Tektronix TDS2024C',
    fallaReportada: 'No enciende fuente de poder primaria tras descarga.',
    diagnostico: 'MOSFET principal en corto y fusible abierto.',
    medicionesTecnicas: '+19V OK, +5V en 0.2 ohm a GND',
    estado: 'En Diagnóstico',
    costoEstimado: 120.0,
    fechaIngreso: DateTime(2026, 11, 20, 9, 30),
  ),
  Reparacion(
    id: 102,
    equipo: 'Fuente de Laboratorio',
    marcaModelo: 'Korad KA3005D',
    fallaReportada: 'Salida inestable en canal principal bajo carga.',
    estado: 'Pendiente',
    costoEstimado: 45.5,
    fechaIngreso: DateTime(2026, 11, 21, 14, 15),
  ),
];

final List<Componente> _sampleComponentes = <Componente>[
  const Componente(
    id: 1,
    nombre: 'MOSFET IRF540N',
    categoria: 'Semiconductores',
    especificacionTecnica: '100V 33A Canal N TO-220',
    cantidadStock: 14,
    ubicacionTaller: 'Gaveta A-02',
    precioUnitario: 2.25,
  ),
  const Componente(
    id: 2,
    nombre: 'Capacitor Electrolítico 470uF 50V',
    categoria: 'Pasivos',
    especificacionTecnica: '105°C Baja ESR',
    cantidadStock: 2,
    ubicacionTaller: 'Gaveta B-05',
    precioUnitario: 0.85,
  ),
  const Componente(
    id: 3,
    nombre: 'Fusible Cerámico 5A',
    categoria: 'Protección',
    especificacionTecnica: '250V 5x20mm acción rápida',
    cantidadStock: 0,
    ubicacionTaller: 'Gaveta C-01',
    precioUnitario: 0.50,
  ),
];

final List<ConsumoComponente> _sampleConsumos = <ConsumoComponente>[
  ConsumoComponente(
    id: 501,
    reparacionId: 101,
    componenteId: 1,
    cantidadUtilizada: 2,
    precioUnitarioMomento: 2.25,
    notasInstalacion: 'Reemplazo en etapa primaria con pasta térmica nueva.',
    fechaAsignacion: DateTime(2026, 11, 22, 11, 0),
    reparacion: _sampleReparaciones.first,
    componente: _sampleComponentes.first,
  ),
];

Future<void> _setSurfaceSize(WidgetTester tester, Size size) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

Future<void> _expectA11yGuidelines(
  WidgetTester tester, {
  bool checkContrast = true,
}) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  if (checkContrast) {
    await expectLater(tester, meetsGuideline(textContrastGuideline));
  }
}

Widget _wrapWithApp({
  required Widget child,
  ThemeData? theme,
  double textScale = 1.0,
}) {
  return MaterialApp(
    theme: theme ?? BitacoraTheme.light(),
    builder: (BuildContext context, Widget? innerChild) {
      return MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
        ),
        child: innerChild!,
      );
    },
    home: child,
  );
}

void main() {
  group('Diseño adaptable — Breakpoints, AppShell y AdaptiveGrid', () {
    testWidgets(
      'AppShell alterna NavigationBar (<600dp), NavigationRail (600-839dp) '
      'y NavigationRail extendido (>=840dp)',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          Widget buildShell() => _wrapWithApp(
            child: AppShell(
              currentIndex: 0,
              onDestinationSelected: (_) {},
              child: const Center(child: Text('Contenido')),
            ),
          );

          await _setSurfaceSize(tester, const Size(400, 800));
          await tester.pumpWidget(buildShell());
          expect(find.byType(NavigationBar), findsOneWidget);
          expect(find.byType(NavigationRail), findsNothing);
          await _expectA11yGuidelines(tester);

          await _setSurfaceSize(tester, const Size(700, 900));
          await tester.pumpWidget(buildShell());
          expect(find.byType(NavigationBar), findsNothing);
          final NavigationRail mediumRail = tester.widget<NavigationRail>(
            find.byType(NavigationRail),
          );
          expect(mediumRail.extended, isFalse);

          await _setSurfaceSize(tester, const Size(1024, 768));
          await tester.pumpWidget(buildShell());
          final NavigationRail expandedRail = tester.widget<NavigationRail>(
            find.byType(NavigationRail),
          );
          expect(expandedRail.extended, isTrue);
          await _expectA11yGuidelines(tester);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'AdaptiveGrid cambia de ListView (1 col) a GridView (2 y 3 cols)',
      (WidgetTester tester) async {
        Widget buildGrid() => _wrapWithApp(
          child: Scaffold(
            body: AdaptiveGrid(
              itemCount: 6,
              itemBuilder: (_, int i) => Card(child: Text('Item $i')),
            ),
          ),
        );

        await _setSurfaceSize(tester, const Size(420, 800));
        await tester.pumpWidget(buildGrid());
        expect(find.byType(ListView), findsOneWidget);
        expect(find.byType(GridView), findsNothing);

        await _setSurfaceSize(tester, const Size(720, 800));
        await tester.pumpWidget(buildGrid());
        final GridView mediumGrid = tester.widget<GridView>(
          find.byType(GridView),
        );
        final mediumDelegate =
            mediumGrid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(mediumDelegate.crossAxisCount, 2);

        await _setSurfaceSize(tester, const Size(1000, 800));
        await tester.pumpWidget(buildGrid());
        final GridView expandedGrid = tester.widget<GridView>(
          find.byType(GridView),
        );
        final expandedDelegate =
            expandedGrid.gridDelegate
                as SliverGridDelegateWithFixedCrossAxisCount;
        expect(expandedDelegate.crossAxisCount, 3);
      },
    );
  });

  group('Pantallas adaptables y accesibilidad (0 overflows + WCAG AA)', () {
    late _MockAuthRepository authRepo;
    late _MockReparacionRepository reparacionRepo;
    late _MockComponenteRepository componenteRepo;
    late _MockTransaccionRepository transaccionRepo;
    late _MockSettingsRepository settingsRepo;

    setUp(() {
      authRepo = _MockAuthRepository();
      reparacionRepo = _MockReparacionRepository();
      componenteRepo = _MockComponenteRepository();
      transaccionRepo = _MockTransaccionRepository();
      settingsRepo = _MockSettingsRepository();

      const AuthUser user = AuthUser(
        id: 'tech-1',
        email: 'mario@taller.ec',
        nombre: 'Mario Soriano',
        especialidad: 'Microsoldadura SMD',
      );
      when(() => authRepo.currentUser).thenReturn(user);
      when(
        () => authRepo.authStateChanges,
      ).thenAnswer((_) => const Stream<AuthUser?>.empty());
      when(() => authRepo.restoreSession()).thenAnswer((_) async => user);

      when(
        () => reparacionRepo.getReparaciones(),
      ).thenAnswer((_) async => _sampleReparaciones);
      when(
        () => reparacionRepo.getReparacionById(101),
      ).thenAnswer((_) async => _sampleReparaciones.first);

      when(
        () => componenteRepo.getComponentes(),
      ).thenAnswer((_) async => _sampleComponentes);

      when(
        () => transaccionRepo.getConsumos(
          reparacionId: any(named: 'reparacionId'),
        ),
      ).thenAnswer((_) async => _sampleConsumos);

      when(() => settingsRepo.getDarkMode()).thenAnswer((_) async => false);
      when(
        () => settingsRepo.getFontSizeLabel(),
      ).thenAnswer((_) async => 'Mediano');
      when(() => settingsRepo.setDarkMode(any())).thenAnswer((_) async {});
      when(() => settingsRepo.setFontSizeLabel(any())).thenAnswer((_) async {});
    });

    testWidgets(
      'LoginScreen y RegisterScreen adaptan 1 y 2 paneles sin overflows y cumplen a11y',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          final AuthViewModel authVm = AuthViewModel(
            repository: authRepo,
            autoInitialize: false,
          );

          await _setSurfaceSize(tester, const Size(360, 720));
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthViewModel>.value(
              value: authVm,
              child: _wrapWithApp(child: const LoginScreen()),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(AppConstants.appTitle), findsOneWidget);
          await _expectA11yGuidelines(tester);

          // Horizontal (>= 600dp): activa AdaptiveTwoPane con panel informativo
          await _setSurfaceSize(tester, const Size(840, 480));
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthViewModel>.value(
              value: authVm,
              child: _wrapWithApp(child: const LoginScreen()),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(AdaptiveTwoPane), findsOneWidget);
          await _expectA11yGuidelines(tester);

          // RegisterScreen en horizontal
          await tester.pumpWidget(
            ChangeNotifierProvider<AuthViewModel>.value(
              value: authVm,
              child: _wrapWithApp(child: const RegisterScreen()),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Crear cuenta de técnico'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'ReparacionesScreen, InventarioScreen y TransaccionesScreen pasan guías a11y '
      'en claro/oscuro y escala Grande (1.15) sin overflows',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          final reparacionesVm = ReparacionesViewModel(
            repository: reparacionRepo,
          );
          final inventarioVm = InventarioViewModel(repository: componenteRepo);
          final transaccionesVm = TransaccionesViewModel(
            repository: transaccionRepo,
            registrarConsumoUseCase: RegistrarConsumoUseCase(transaccionRepo),
          );

          await reparacionesVm.loadReparaciones();
          await inventarioVm.loadComponentes();
          await transaccionesVm.loadConsumos();

          Widget buildProviders(Widget child, {ThemeData? theme}) {
            return MultiProvider(
              providers: [
                ChangeNotifierProvider<ReparacionesViewModel>.value(
                  value: reparacionesVm,
                ),
                ChangeNotifierProvider<InventarioViewModel>.value(
                  value: inventarioVm,
                ),
                ChangeNotifierProvider<TransaccionesViewModel>.value(
                  value: transaccionesVm,
                ),
              ],
              child: _wrapWithApp(
                theme: theme ?? BitacoraTheme.light(fontScale: 1.15),
                child: child,
              ),
            );
          }

          // Tablet horizontal con escala Grande (1.15)
          await _setSurfaceSize(tester, const Size(900, 620));

          await tester.pumpWidget(buildProviders(const ReparacionesScreen()));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Osciloscopio Digital'), findsOneWidget);
          await _expectA11yGuidelines(tester);

          await tester.pumpWidget(
            buildProviders(
              const InventarioScreen(),
              theme: BitacoraTheme.dark(fontScale: 1.15),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('MOSFET IRF540N'), findsOneWidget);
          await _expectA11yGuidelines(tester);

          await tester.pumpWidget(buildProviders(const TransaccionesScreen()));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('MOSFET IRF540N'), findsOneWidget);
          await _expectA11yGuidelines(tester);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'ReparacionDetailScreen y AsignarComponenteScreen usan dos paneles en horizontal '
      'sin desbordamientos y cumplen a11y',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          final reparacionesVm = ReparacionesViewModel(
            repository: reparacionRepo,
          );
          final inventarioVm = InventarioViewModel(repository: componenteRepo);
          final transaccionesVm = TransaccionesViewModel(
            repository: transaccionRepo,
            registrarConsumoUseCase: RegistrarConsumoUseCase(transaccionRepo),
          );

          await reparacionesVm.loadReparaciones();
          await inventarioVm.loadComponentes();
          await transaccionesVm.loadConsumos(reparacionId: 101);

          Widget wrap(Widget child) {
            return MultiProvider(
              providers: [
                ChangeNotifierProvider<ReparacionesViewModel>.value(
                  value: reparacionesVm,
                ),
                ChangeNotifierProvider<InventarioViewModel>.value(
                  value: inventarioVm,
                ),
                ChangeNotifierProvider<TransaccionesViewModel>.value(
                  value: transaccionesVm,
                ),
              ],
              child: _wrapWithApp(child: child),
            );
          }

          await _setSurfaceSize(tester, const Size(900, 620));

          await tester.pumpWidget(
            wrap(const ReparacionDetailScreen(reparacionId: 101)),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(AdaptiveTwoPane), findsOneWidget);
          await _expectA11yGuidelines(tester);

          await tester.pumpWidget(
            wrap(const AsignarComponenteScreen(initialReparacionId: 101)),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(AdaptiveTwoPane), findsOneWidget);
          await _expectA11yGuidelines(tester);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'ConfiguracionScreen aplica tema oscuro/escala tipográfica y cumple a11y',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          final authVm = AuthViewModel(
            repository: authRepo,
            autoInitialize: false,
          );
          final settingsVm = SettingsViewModel(repository: settingsRepo);
          await settingsVm.loadSettings();

          await _setSurfaceSize(tester, const Size(840, 520));
          await tester.pumpWidget(
            MultiProvider(
              providers: [
                ChangeNotifierProvider<AuthViewModel>.value(value: authVm),
                ChangeNotifierProvider<SettingsViewModel>.value(
                  value: settingsVm,
                ),
              ],
              child: AnimatedBuilder(
                animation: settingsVm,
                builder: (_, _) => _wrapWithApp(
                  theme: settingsVm.isDarkMode
                      ? BitacoraTheme.dark(fontScale: settingsVm.fontScale)
                      : BitacoraTheme.light(fontScale: settingsVm.fontScale),
                  child: const ConfiguracionScreen(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(AdaptiveTwoPane), findsOneWidget);
          await _expectA11yGuidelines(tester);

          await tester.ensureVisible(find.text('Grande'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Grande'));
          await tester.pumpAndSettle();
          expect(settingsVm.fontSizeLabel, 'Grande');
          expect(settingsVm.fontScale, 1.15);
          expect(tester.takeException(), isNull);
        } finally {
          handle.dispose();
        }
      },
    );

    testWidgets(
      'StatusBadge y AsyncStateView exponen Semantics, tooltips y acciones accesibles',
      (WidgetTester tester) async {
        final SemanticsHandle handle = tester.ensureSemantics();
        try {
          bool retried = false;

          await _setSurfaceSize(tester, const Size(400, 700));
          await tester.pumpWidget(
            _wrapWithApp(
              child: Scaffold(
                body: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: StatusBadge(estado: 'En Diagnóstico'),
                    ),
                    Expanded(
                      child: AsyncStateView(
                        isLoading: false,
                        isEmpty: true,
                        errorMessage: 'Sin conexión a Supabase.',
                        onRetry: () async {
                          retried = true;
                        },
                        child: const SizedBox.shrink(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.bySemanticsLabel('Estado de reparación: En Diagnóstico'),
            findsOneWidget,
          );
          await _expectA11yGuidelines(tester);

          await tester.tap(find.text('Reintentar'));
          await tester.pumpAndSettle();
          expect(retried, isTrue);
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
