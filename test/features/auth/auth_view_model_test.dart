import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/auth/data/supabase_auth_repository.dart';
import 'package:bitacora_electronica_flutter/features/auth/data/supabase_auth_service.dart';
import 'package:bitacora_electronica_flutter/features/auth/domain/auth_repository.dart';
import 'package:bitacora_electronica_flutter/features/auth/domain/auth_user.dart';
import 'package:bitacora_electronica_flutter/features/auth/presentation/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

class MockAuthRepository extends Mock implements AuthRepository {}

class MockSupabaseAuthService extends Mock implements SupabaseAuthService {}

void main() {
  const demoUser = AuthUser(
    id: 'user-123',
    email: 'tecnico@taller.ec',
    nombre: 'Anthony Solórzano',
    especialidad: 'Microsoldadura SMD',
  );

  group('AuthViewModel', () {
    late MockAuthRepository repository;
    late StreamController<AuthUser?> authController;

    setUp(() {
      repository = MockAuthRepository();
      authController = StreamController<AuthUser?>.broadcast();
      when(() => repository.currentUser).thenReturn(null);
      when(
        () => repository.authStateChanges,
      ).thenAnswer((_) => authController.stream);
    });

    tearDown(() async {
      await authController.close();
    });

    test('restoreSession restaura el usuario autenticado correctamente', () async {
      when(
        () => repository.restoreSession(),
      ).thenAnswer((_) async => demoUser);

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      await viewModel.restoreSession();

      expect(viewModel.isInitializing, isFalse);
      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.currentUser, demoUser);
      expect(viewModel.errorMessage, isNull);
      verify(() => repository.restoreSession()).called(1);
    });

    test('restoreSession mantiene estado no autenticado si no hay sesión', () async {
      when(() => repository.restoreSession()).thenAnswer((_) async => null);

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      await viewModel.restoreSession();

      expect(viewModel.isInitializing, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(viewModel.currentUser, isNull);
      expect(viewModel.errorMessage, isNull);
    });

    test('restoreSession captura AppFailure sin quedar bloqueado', () async {
      when(() => repository.restoreSession()).thenThrow(
        const AppFailure('No se pudo restaurar la sesión.'),
      );

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      await viewModel.restoreSession();

      expect(viewModel.isInitializing, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(viewModel.errorMessage, 'No se pudo restaurar la sesión.');
    });

    test('signIn exitoso autentica al usuario y retorna true', () async {
      when(
        () => repository.signIn(
          email: 'tecnico@taller.ec',
          password: 'password123',
        ),
      ).thenAnswer((_) async => demoUser);

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      final result = await viewModel.signIn(
        email: 'tecnico@taller.ec',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.currentUser, demoUser);
      expect(viewModel.errorMessage, isNull);
      verify(
        () => repository.signIn(
          email: 'tecnico@taller.ec',
          password: 'password123',
        ),
      ).called(1);
    });

    test('signIn fallido expone mensaje claro de AppFailure y retorna false', () async {
      when(
        () => repository.signIn(
          email: 'tecnico@taller.ec',
          password: 'wrong',
        ),
      ).thenThrow(
        const AppFailure('Correo electrónico o contraseña incorrectos.'),
      );

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      final result = await viewModel.signIn(
        email: 'tecnico@taller.ec',
        password: 'wrong',
      );

      expect(result, isFalse);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(
        viewModel.errorMessage,
        'Correo electrónico o contraseña incorrectos.',
      );
    });

    test('signUp exitoso registra y autentica al técnico', () async {
      when(
        () => repository.signUp(
          email: 'tecnico@taller.ec',
          password: 'password123',
          nombre: 'Anthony Solórzano',
          especialidad: 'Microsoldadura SMD',
        ),
      ).thenAnswer((_) async => demoUser);

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      final result = await viewModel.signUp(
        email: 'tecnico@taller.ec',
        password: 'password123',
        nombre: 'Anthony Solórzano',
        especialidad: 'Microsoldadura SMD',
      );

      expect(result, isTrue);
      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.currentUser?.displayName, 'Anthony Solórzano');
      expect(viewModel.errorMessage, isNull);
    });

    test('signUp fallido expone error de correo duplicado', () async {
      when(
        () => repository.signUp(
          email: 'tecnico@taller.ec',
          password: 'password123',
          nombre: 'Anthony Solórzano',
          especialidad: 'Microsoldadura SMD',
        ),
      ).thenThrow(
        const AppFailure(
          'Ya existe una cuenta registrada con este correo electrónico.',
        ),
      );

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      final result = await viewModel.signUp(
        email: 'tecnico@taller.ec',
        password: 'password123',
        nombre: 'Anthony Solórzano',
        especialidad: 'Microsoldadura SMD',
      );

      expect(result, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(
        viewModel.errorMessage,
        'Ya existe una cuenta registrada con este correo electrónico.',
      );
    });

    test('signOut limpia la sesión activa y notifica listeners', () async {
      when(() => repository.currentUser).thenReturn(demoUser);
      when(() => repository.signOut()).thenAnswer((_) async {});

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      expect(viewModel.isAuthenticated, isTrue);

      await viewModel.signOut();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isAuthenticated, isFalse);
      expect(viewModel.currentUser, isNull);
      expect(viewModel.errorMessage, isNull);
      verify(() => repository.signOut()).called(1);
    });

    test('reacciona a authStateChanges externos y clearError limpia errores', () async {
      when(
        () => repository.signIn(email: 'a@b.c', password: '123'),
      ).thenThrow(const AppFailure('Error de red'));

      final viewModel = AuthViewModel(
        repository: repository,
        autoInitialize: false,
      );
      addTearDown(viewModel.dispose);

      var notifications = 0;
      viewModel.addListener(() => notifications++);

      authController.add(demoUser);
      await Future<void>.delayed(Duration.zero);

      expect(viewModel.isAuthenticated, isTrue);
      expect(viewModel.currentUser, demoUser);
      expect(notifications, greaterThanOrEqualTo(1));

      authController.add(null);
      await Future<void>.delayed(Duration.zero);
      expect(viewModel.isAuthenticated, isFalse);

      await viewModel.signIn(email: 'a@b.c', password: '123');
      expect(viewModel.errorMessage, 'Error de red');

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);
    });
  });

  group('SupabaseAuthRepository', () {
    late MockSupabaseAuthService authService;
    late SupabaseAuthRepository repository;

    setUp(() {
      authService = MockSupabaseAuthService();
      repository = SupabaseAuthRepository(authService: authService);
    });

    test('mapea AuthException de credenciales inválidas a AppFailure', () async {
      when(
        () => authService.signIn(
          email: 'tecnico@taller.ec',
          password: 'bad',
        ),
      ).thenThrow(const AuthException('Invalid login credentials'));

      await expectLater(
        () => repository.signIn(email: 'tecnico@taller.ec', password: 'bad'),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.message,
            'message',
            'Correo electrónico o contraseña incorrectos.',
          ),
        ),
      );
    });

    test('mapea SocketException a AppFailure de red', () async {
      when(
        () => authService.signUp(
          email: 'tecnico@taller.ec',
          password: 'password123',
          nombre: 'Anthony',
          especialidad: 'Electrónica',
        ),
      ).thenThrow(const SocketException('Failed host lookup'));

      await expectLater(
        () => repository.signUp(
          email: 'tecnico@taller.ec',
          password: 'password123',
          nombre: 'Anthony',
          especialidad: 'Electrónica',
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'network_error'),
        ),
      );
    });

    test('restoreSession limpia sesión inválida si falla el refresco', () async {
      when(
        () => authService.restoreSession(),
      ).thenThrow(const AuthException('Invalid Refresh Token'));
      when(() => authService.signOut()).thenAnswer((_) async {});

      final user = await repository.restoreSession();

      expect(user, isNull);
      verify(() => authService.signOut()).called(1);
    });
  });
}
