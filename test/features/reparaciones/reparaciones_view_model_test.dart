import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion_repository.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/presentation/reparaciones_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockReparacionRepository extends Mock implements ReparacionRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const Reparacion(
        equipo: 'Fallback',
        marcaModelo: 'Modelo',
        fallaReportada: 'Falla',
      ),
    );
  });

  final reparacion1 = Reparacion(
    id: 1,
    equipo: 'Fuente Conmutada',
    marcaModelo: 'Mean Well LRS-350',
    fallaReportada: 'Sin voltaje de salida 24V',
    diagnostico: 'MOSFET primario en corto',
    estado: 'En Diagnóstico',
    costoEstimado: 42.50,
    fechaIngreso: DateTime.utc(2026, 12, 1, 9, 0),
  );

  final reparacion2 = Reparacion(
    id: 2,
    equipo: 'Osciloscopio Digital',
    marcaModelo: 'Rigol DS1054Z',
    fallaReportada: 'Canal 1 sin trazo',
    diagnostico: 'Atenuador dañado',
    estado: 'Pendiente',
    costoEstimado: 85.00,
    fechaIngreso: DateTime.utc(2026, 12, 2, 11, 30),
  );

  final reparacionNueva = const Reparacion(
    equipo: 'Estación de Soldadura',
    marcaModelo: 'Hakko FX-888D',
    fallaReportada: 'No calienta la resistencia',
    estado: 'Pendiente',
    costoEstimado: 30.00,
  );

  group('ReparacionesViewModel', () {
    late MockReparacionRepository repository;
    late ReparacionesViewModel viewModel;

    setUp(() {
      repository = MockReparacionRepository();
      viewModel = ReparacionesViewModel(repository: repository);
    });

    tearDown(() {
      viewModel.dispose();
    });

    test('inicia con estado vacío, filtros por defecto y listas inmutables', () {
      expect(viewModel.reparaciones, isEmpty);
      expect(viewModel.filteredReparaciones, isEmpty);
      expect(viewModel.isEmpty, isTrue);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.selectedEstado, ReparacionesViewModel.allEstadoFilter);
      expect(viewModel.searchQuery, isEmpty);
      expect(viewModel.errorMessage, isNull);
      expect(
        () => viewModel.reparaciones.add(reparacion1),
        throwsUnsupportedError,
      );
      expect(
        () => viewModel.filteredReparaciones.add(reparacion1),
        throwsUnsupportedError,
      );
    });

    test('loadReparaciones carga el listado y actualiza estados correctamente', () async {
      when(
        () => repository.getReparaciones(),
      ).thenAnswer((_) async => [reparacion1, reparacion2]);

      final loadingStates = <bool>[];
      viewModel.addListener(() {
        loadingStates.add(viewModel.isLoading);
      });

      await viewModel.loadReparaciones();

      expect(loadingStates, [true, false]);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isEmpty, isFalse);
      expect(viewModel.reparaciones, [reparacion1, reparacion2]);
      expect(viewModel.errorMessage, isNull);
      verify(() => repository.getReparaciones()).called(1);
    });

    test('loadReparaciones evita peticiones concurrentes duplicadas', () async {
      final completer = Completer<List<Reparacion>>();
      when(
        () => repository.getReparaciones(),
      ).thenAnswer((_) => completer.future);

      final firstCall = viewModel.loadReparaciones();
      final secondCall = viewModel.loadReparaciones();

      expect(viewModel.isLoading, isTrue);
      completer.complete([reparacion1]);
      await Future.wait([firstCall, secondCall]);

      verify(() => repository.getReparaciones()).called(1);
      expect(viewModel.reparaciones, [reparacion1]);
      expect(viewModel.isLoading, isFalse);
    });

    test('loadReparaciones captura AppFailure y errores de red legibles', () async {
      when(() => repository.getReparaciones()).thenThrow(
        const AppFailure('Sin conexión al servidor remoto.', code: 'network'),
      );

      await viewModel.loadReparaciones();

      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isEmpty, isTrue);
      expect(viewModel.errorMessage, 'Sin conexión al servidor remoto.');

      when(
        () => repository.getReparaciones(),
      ).thenThrow(const SocketException('Failed host lookup'));

      await viewModel.loadReparaciones();

      expect(viewModel.isLoading, isFalse);
      expect(
        viewModel.errorMessage,
        'No hay conexión a internet. Verifica tu red e intenta nuevamente.',
      );
    });

    test('setEstadoFilter y setSearchQuery filtran en memoria sin perder isEmpty global', () async {
      when(
        () => repository.getReparaciones(),
      ).thenAnswer((_) async => [reparacion1, reparacion2]);
      await viewModel.loadReparaciones();

      viewModel.setEstadoFilter('Pendiente');
      expect(viewModel.selectedEstado, 'Pendiente');
      expect(viewModel.filteredReparaciones, [reparacion2]);

      viewModel.setSearchQuery('rigol');
      expect(viewModel.filteredReparaciones, [reparacion2]);

      viewModel.setSearchQuery('inexistente');
      expect(viewModel.filteredReparaciones, isEmpty);
      expect(viewModel.isEmpty, isFalse);

      viewModel.setEstadoFilter('');
      expect(viewModel.selectedEstado, ReparacionesViewModel.allEstadoFilter);
      viewModel.setSearchQuery('mosfet');
      expect(viewModel.filteredReparaciones, [reparacion1]);
    });

    test('getReparacionById retorna registro y sincroniza caché; maneja error', () async {
      when(
        () => repository.getReparacionById(1),
      ).thenAnswer((_) async => reparacion1);

      final found = await viewModel.getReparacionById(1);

      expect(found, reparacion1);
      expect(viewModel.reparaciones, [reparacion1]);
      expect(viewModel.errorMessage, isNull);

      when(
        () => repository.getReparacionById(99),
      ).thenThrow(const AppFailure('No se encontró la reparación.'));

      final missing = await viewModel.getReparacionById(99);

      expect(missing, isNull);
      expect(viewModel.errorMessage, 'No se encontró la reparación.');
    });

    test('createReparacion agrega al inicio en éxito y evita guardados concurrentes', () async {
      final completer = Completer<Reparacion>();
      final creada = reparacionNueva.copyWith(id: 10);
      when(
        () => repository.createReparacion(reparacionNueva),
      ).thenAnswer((_) => completer.future);

      final firstSave = viewModel.createReparacion(reparacionNueva);
      expect(viewModel.isSaving, isTrue);

      final concurrentSave = await viewModel.createReparacion(reparacionNueva);
      expect(concurrentSave, isFalse);

      completer.complete(creada);
      final result = await firstSave;

      expect(result, isTrue);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.reparaciones.first, creada);
      verify(() => repository.createReparacion(reparacionNueva)).called(1);
    });

    test('createReparacion retorna false y expone errorMessage si falla', () async {
      when(
        () => repository.createReparacion(any()),
      ).thenThrow(const AppFailure('Error al registrar reparación.'));

      final result = await viewModel.createReparacion(reparacionNueva);

      expect(result, isFalse);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.errorMessage, 'Error al registrar reparación.');
    });

    test('updateReparacion actualiza elemento en lista y maneja error', () async {
      when(
        () => repository.getReparaciones(),
      ).thenAnswer((_) async => [reparacion1, reparacion2]);
      await viewModel.loadReparaciones();

      final actualizada = reparacion1.copyWith(estado: 'Terminado');
      when(
        () => repository.updateReparacion(actualizada),
      ).thenAnswer((_) async => actualizada);

      final ok = await viewModel.updateReparacion(actualizada);
      expect(ok, isTrue);
      expect(viewModel.reparaciones.first.estado, 'Terminado');

      when(
        () => repository.updateReparacion(actualizada),
      ).thenThrow(const AppFailure('No se pudo actualizar.'));

      final failed = await viewModel.updateReparacion(actualizada);
      expect(failed, isFalse);
      expect(viewModel.errorMessage, 'No se pudo actualizar.');
    });

    test('deleteReparacion elimina elemento y conserva lista si falla', () async {
      when(
        () => repository.getReparaciones(),
      ).thenAnswer((_) async => [reparacion1, reparacion2]);
      await viewModel.loadReparaciones();

      when(() => repository.deleteReparacion(1)).thenAnswer((_) async {});

      final ok = await viewModel.deleteReparacion(1);
      expect(ok, isTrue);
      expect(viewModel.reparaciones, [reparacion2]);

      when(
        () => repository.deleteReparacion(2),
      ).thenThrow(const AppFailure('Tiene consumos asociados.'));

      final failed = await viewModel.deleteReparacion(2);
      expect(failed, isFalse);
      expect(viewModel.reparaciones, [reparacion2]);
      expect(viewModel.errorMessage, 'Tiene consumos asociados.');

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);
    });
  });
}
