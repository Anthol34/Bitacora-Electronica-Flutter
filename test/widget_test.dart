import 'package:bitacora_electronica_flutter/app/app.dart';
import 'package:bitacora_electronica_flutter/core/constants/app_constants.dart';
import 'package:bitacora_electronica_flutter/features/auth/domain/auth_repository.dart';
import 'package:bitacora_electronica_flutter/features/auth/domain/auth_user.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/domain/settings_repository.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente_repository.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion_repository.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/transaccion_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockReparacionRepository extends Mock implements ReparacionRepository {}

class _MockComponenteRepository extends Mock implements ComponenteRepository {}

class _MockTransaccionRepository extends Mock
    implements TransaccionRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  testWidgets(
    'BitacoraApp redirige a Login cuando no existe sesión autenticada',
    (WidgetTester tester) async {
      final authRepo = _MockAuthRepository();
      final reparacionRepo = _MockReparacionRepository();
      final componenteRepo = _MockComponenteRepository();
      final transaccionRepo = _MockTransaccionRepository();
      final settingsRepo = _MockSettingsRepository();

      when(() => authRepo.currentUser).thenReturn(null);
      when(
        () => authRepo.authStateChanges,
      ).thenAnswer((_) => const Stream<AuthUser?>.empty());
      when(() => authRepo.restoreSession()).thenAnswer((_) async => null);
      when(() => settingsRepo.getDarkMode()).thenAnswer((_) async => false);
      when(
        () => settingsRepo.getFontSizeLabel(),
      ).thenAnswer((_) async => 'Mediano');

      await tester.pumpWidget(
        BitacoraApp(
          authRepository: authRepo,
          reparacionRepository: reparacionRepo,
          componenteRepository: componenteRepo,
          transaccionRepository: transaccionRepo,
          settingsRepository: settingsRepo,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(AppConstants.appTitle), findsOneWidget);
      expect(find.text('Iniciar sesión'), findsWidgets);
    },
  );
}
