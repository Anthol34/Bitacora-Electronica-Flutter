import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente_repository.dart';
import 'package:bitacora_electronica_flutter/features/inventario/presentation/inventario_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockComponenteRepository extends Mock implements ComponenteRepository {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const Componente(nombre: 'Fallback', categoria: 'Pasivos'),
    );
  });

  const componenteA = Componente(
    id: 1,
    nombre: 'Capacitor Electrolítico 1000uF',
    categoria: 'Pasivos',
    especificacionTecnica: '25V 105°C',
    cantidadStock: 18,
    ubicacionTaller: 'Cajón B2',
    precioUnitario: 0.75,
  );

  const componenteB = Componente(
    id: 2,
    nombre: 'MOSFET IRF540N',
    categoria: 'Semiconductores',
    especificacionTecnica: '100V 33A TO-220',
    cantidadStock: 6,
    ubicacionTaller: 'Gaveta A1',
    precioUnitario: 2.20,
  );

  const nuevoComponente = Componente(
    nombre: 'Diodo Schottky 1N5819',
    categoria: 'Semiconductores',
    especificacionTecnica: '40V 1A',
    cantidadStock: 25,
    ubicacionTaller: 'Gaveta A3',
    precioUnitario: 0.35,
  );

  group('InventarioViewModel', () {
    late MockComponenteRepository repository;
    late InventarioViewModel viewModel;

    setUp(() {
      repository = MockComponenteRepository();
      viewModel = InventarioViewModel(repository: repository);
    });

    tearDown(() {
      viewModel.dispose();
    });

    test('inicia vacío con categoría Todas y listas inmutables', () {
      expect(viewModel.componentes, isEmpty);
      expect(viewModel.filteredComponentes, isEmpty);
      expect(viewModel.isEmpty, isTrue);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isSaving, isFalse);
      expect(
        viewModel.selectedCategoria,
        InventarioViewModel.allCategoriaFilter,
      );
      expect(viewModel.searchQuery, isEmpty);
      expect(viewModel.errorMessage, isNull);
      expect(
        () => viewModel.componentes.add(componenteA),
        throwsUnsupportedError,
      );
      expect(
        () => viewModel.filteredComponentes.add(componenteA),
        throwsUnsupportedError,
      );
    });

    test('loadComponentes carga inventario y deduplica cargas concurrentes', () async {
      final completer = Completer<List<Componente>>();
      when(
        () => repository.getComponentes(),
      ).thenAnswer((_) => completer.future);

      final f1 = viewModel.loadComponentes();
      final f2 = viewModel.loadComponentes();
      expect(viewModel.isLoading, isTrue);

      completer.complete([componenteA, componenteB]);
      await Future.wait([f1, f2]);

      verify(() => repository.getComponentes()).called(1);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isEmpty, isFalse);
      expect(viewModel.componentes, [componenteA, componenteB]);
      expect(viewModel.errorMessage, isNull);
    });

    test('loadComponentes mapea AppFailure y errores de red a errorMessage', () async {
      when(
        () => repository.getComponentes(),
      ).thenThrow(const AppFailure('Error de permisos en inventario.'));

      await viewModel.loadComponentes();
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, 'Error de permisos en inventario.');

      when(
        () => repository.getComponentes(),
      ).thenThrow(const SocketException('Network is unreachable'));

      await viewModel.loadComponentes();
      expect(
        viewModel.errorMessage,
        'No hay conexión a internet. Verifica tu red e intenta nuevamente.',
      );
    });

    test('setCategoriaFilter y setSearchQuery filtran por categoría, ubicación y especificación', () async {
      when(
        () => repository.getComponentes(),
      ).thenAnswer((_) async => [componenteA, componenteB]);
      await viewModel.loadComponentes();

      viewModel.setCategoriaFilter('Semiconductores');
      expect(viewModel.filteredComponentes, [componenteB]);

      viewModel.setSearchQuery('gaveta a1');
      expect(viewModel.filteredComponentes, [componenteB]);

      viewModel.setCategoriaFilter('Todos');
      viewModel.setSearchQuery('105°c');
      expect(viewModel.filteredComponentes, [componenteA]);

      viewModel.setCategoriaFilter('');
      expect(
        viewModel.selectedCategoria,
        InventarioViewModel.allCategoriaFilter,
      );
      viewModel.setSearchQuery('');
      expect(viewModel.filteredComponentes, [componenteA, componenteB]);
    });

    test('getComponenteById retorna componente y actualiza caché o expone error', () async {
      when(
        () => repository.getComponenteById(2),
      ).thenAnswer((_) async => componenteB);

      final found = await viewModel.getComponenteById(2);
      expect(found, componenteB);
      expect(viewModel.componentes, [componenteB]);

      when(
        () => repository.getComponenteById(500),
      ).thenThrow(const AppFailure('Componente no encontrado.'));

      final missing = await viewModel.getComponenteById(500);
      expect(missing, isNull);
      expect(viewModel.errorMessage, 'Componente no encontrado.');
    });

    test('createComponente inserta manteniendo orden alfabético y maneja errores', () async {
      when(
        () => repository.getComponentes(),
      ).thenAnswer((_) async => [componenteA, componenteB]);
      await viewModel.loadComponentes();

      final creado = nuevoComponente.copyWith(id: 3);
      when(
        () => repository.createComponente(nuevoComponente),
      ).thenAnswer((_) async => creado);

      final ok = await viewModel.createComponente(nuevoComponente);
      expect(ok, isTrue);
      expect(viewModel.componentes.map((c) => c.nombre).toList(), [
        'Capacitor Electrolítico 1000uF',
        'Diodo Schottky 1N5819',
        'MOSFET IRF540N',
      ]);

      when(
        () => repository.createComponente(any()),
      ).thenThrow(const AppFailure('No se pudo crear componente.'));

      final failed = await viewModel.createComponente(nuevoComponente);
      expect(failed, isFalse);
      expect(viewModel.errorMessage, 'No se pudo crear componente.');
    });

    test('updateComponente actualiza stock y previene guardado concurrente', () async {
      when(
        () => repository.getComponentes(),
      ).thenAnswer((_) async => [componenteA, componenteB]);
      await viewModel.loadComponentes();

      final completer = Completer<Componente>();
      final actualizado = componenteB.copyWith(cantidadStock: 12);
      when(
        () => repository.updateComponente(actualizado),
      ).thenAnswer((_) => completer.future);

      final firstSave = viewModel.updateComponente(actualizado);
      expect(viewModel.isSaving, isTrue);
      expect(await viewModel.updateComponente(actualizado), isFalse);

      completer.complete(actualizado);
      final ok = await firstSave;

      expect(ok, isTrue);
      expect(viewModel.isSaving, isFalse);
      expect(
        viewModel.componentes.firstWhere((c) => c.id == 2).cantidadStock,
        12,
      );
    });

    test('deleteComponente elimina del estado y limpia errores con clearError', () async {
      when(
        () => repository.getComponentes(),
      ).thenAnswer((_) async => [componenteA, componenteB]);
      await viewModel.loadComponentes();

      when(() => repository.deleteComponente(1)).thenAnswer((_) async {});
      expect(await viewModel.deleteComponente(1), isTrue);
      expect(viewModel.componentes, [componenteB]);

      when(
        () => repository.deleteComponente(2),
      ).thenThrow(const AppFailure('Componente en uso en reparaciones.'));
      expect(await viewModel.deleteComponente(2), isFalse);
      expect(viewModel.componentes, [componenteB]);
      expect(viewModel.errorMessage, 'Componente en uso en reparaciones.');

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);
    });
  });
}
