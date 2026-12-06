import 'dart:async';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/data/shared_prefs_settings_repository.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/domain/settings_repository.dart';
import 'package:bitacora_electronica_flutter/features/configuracion/presentation/settings_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockSettingsRepository extends Mock implements SettingsRepository {}

void main() {
  group('SettingsViewModel', () {
    late MockSettingsRepository repository;
    late SettingsViewModel viewModel;

    setUp(() {
      repository = MockSettingsRepository();
      viewModel = SettingsViewModel(repository: repository);
    });

    tearDown(() {
      viewModel.dispose();
    });

    test('inicia con modo claro y fuente Mediano (1.0)', () {
      expect(viewModel.isDarkMode, isFalse);
      expect(viewModel.fontSizeLabel, 'Mediano');
      expect(viewModel.fontScale, 1.0);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, isNull);
    });

    test('loadSettings carga modo oscuro, escala válida y normaliza valores inválidos', () async {
      when(() => repository.getDarkMode()).thenAnswer((_) async => true);
      when(
        () => repository.getFontSizeLabel(),
      ).thenAnswer((_) async => 'Grande');

      await viewModel.loadSettings();

      expect(viewModel.isDarkMode, isTrue);
      expect(viewModel.fontSizeLabel, 'Grande');
      expect(viewModel.fontScale, 1.15);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, isNull);

      when(() => repository.getDarkMode()).thenAnswer((_) async => false);
      when(
        () => repository.getFontSizeLabel(),
      ).thenAnswer((_) async => 'Desconocido');

      await viewModel.loadSettings();

      expect(viewModel.isDarkMode, isFalse);
      expect(viewModel.fontSizeLabel, 'Mediano');
      expect(viewModel.fontScale, 1.0);
    });

    test('loadSettings deduplica llamadas concurrentes', () async {
      final darkCompleter = Completer<bool>();
      when(() => repository.getDarkMode()).thenAnswer((_) => darkCompleter.future);
      when(
        () => repository.getFontSizeLabel(),
      ).thenAnswer((_) async => 'Pequeño');

      final f1 = viewModel.loadSettings();
      final f2 = viewModel.loadSettings();
      expect(viewModel.isLoading, isTrue);

      darkCompleter.complete(true);
      await Future.wait([f1, f2]);

      verify(() => repository.getDarkMode()).called(1);
      verify(() => repository.getFontSizeLabel()).called(1);
      expect(viewModel.fontSizeLabel, 'Pequeño');
      expect(viewModel.fontScale, 0.9);
      expect(viewModel.isLoading, isFalse);
    });

    test('loadSettings captura errores sin bloquear el estado', () async {
      when(
        () => repository.getDarkMode(),
      ).thenThrow(const AppFailure('Error leyendo preferencias.'));
      when(
        () => repository.getFontSizeLabel(),
      ).thenAnswer((_) async => 'Mediano');

      await viewModel.loadSettings();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, 'Error leyendo preferencias.');
    });

    test('setDarkMode persiste cambios, omite no-ops y revierte si falla', () async {
      when(() => repository.setDarkMode(true)).thenAnswer((_) async {});

      await viewModel.setDarkMode(false);
      verifyNever(() => repository.setDarkMode(any()));

      await viewModel.setDarkMode(true);
      expect(viewModel.isDarkMode, isTrue);
      verify(() => repository.setDarkMode(true)).called(1);

      when(
        () => repository.setDarkMode(false),
      ).thenThrow(Exception('disk error'));

      await viewModel.setDarkMode(false);
      expect(viewModel.isDarkMode, isTrue);
      expect(
        viewModel.errorMessage,
        'No se pudieron guardar o cargar las preferencias locales.',
      );

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);
    });

    test('setFontSize actualiza escala, normaliza etiqueta inválida y revierte en error', () async {
      when(() => repository.setFontSizeLabel('Pequeño')).thenAnswer((_) async {});
      when(() => repository.setFontSizeLabel('Grande')).thenAnswer((_) async {});

      await viewModel.setFontSize('Invalido');
      verifyNever(() => repository.setFontSizeLabel(any()));
      expect(viewModel.fontSizeLabel, 'Mediano');
      expect(viewModel.fontScale, 1.0);

      await viewModel.setFontSize('Pequeño');
      expect(viewModel.fontSizeLabel, 'Pequeño');
      expect(viewModel.fontScale, 0.9);

      await viewModel.setFontSize('Grande');
      expect(viewModel.fontSizeLabel, 'Grande');
      expect(viewModel.fontScale, 1.15);

      when(
        () => repository.setFontSizeLabel('Mediano'),
      ).thenThrow(const AppFailure('No se pudo guardar el tamaño.'));

      await viewModel.setFontSize('Mediano');
      expect(viewModel.fontSizeLabel, 'Grande');
      expect(viewModel.fontScale, 1.15);
      expect(viewModel.errorMessage, 'No se pudo guardar el tamaño.');
    });
  });

  group('SharedPrefsSettingsRepository', () {
    test('lee valores por defecto y persiste preferencias visuales en SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SharedPrefsSettingsRepository();

      expect(await repository.getDarkMode(), isFalse);
      expect(await repository.getFontSizeLabel(), 'Mediano');

      await repository.setDarkMode(true);
      await repository.setFontSizeLabel('Grande');

      expect(await repository.getDarkMode(), isTrue);
      expect(await repository.getFontSizeLabel(), 'Grande');
    });
  });
}
