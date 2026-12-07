import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/consumo_componente.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/registrar_consumo_use_case.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/transaccion_repository.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/presentation/transacciones_view_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTransaccionRepository extends Mock implements TransaccionRepository {}

class MockRegistrarConsumoUseCase extends Mock
    implements RegistrarConsumoUseCase {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const Reparacion(
        id: 1,
        equipo: 'Fallback',
        marcaModelo: 'Modelo',
        fallaReportada: 'Falla',
      ),
    );
    registerFallbackValue(
      const Componente(
        id: 1,
        nombre: 'Fallback',
        categoria: 'Pasivos',
        cantidadStock: 10,
      ),
    );
  });

  final reparacion10 = Reparacion(
    id: 10,
    equipo: 'Inversor Solar',
    marcaModelo: 'Growatt 3kW',
    fallaReportada: 'Fallo etapa DC-AC',
    estado: 'En Diagnóstico',
  );

  const componente5 = Componente(
    id: 5,
    nombre: 'IGBT FGA25N120',
    categoria: 'Semiconductores',
    cantidadStock: 8,
    precioUnitario: 4.50,
  );

  final consumo1 = ConsumoComponente(
    id: 1,
    reparacionId: 10,
    componenteId: 5,
    cantidadUtilizada: 2,
    precioUnitarioMomento: 4.50,
    notasInstalacion: 'Etapa puente H',
    reparacion: reparacion10,
    componente: componente5,
  );

  const consumo2 = ConsumoComponente(
    id: 2,
    reparacionId: 20,
    componenteId: 5,
    cantidadUtilizada: 1,
    precioUnitarioMomento: 4.50,
    notasInstalacion: 'Prueba banco',
  );

  group('TransaccionesViewModel', () {
    late MockTransaccionRepository repository;
    late MockRegistrarConsumoUseCase useCase;
    late int stockReloadCount;
    late TransaccionesViewModel viewModel;

    setUp(() {
      repository = MockTransaccionRepository();
      useCase = MockRegistrarConsumoUseCase();
      stockReloadCount = 0;
      viewModel = TransaccionesViewModel(
        repository: repository,
        registrarConsumoUseCase: useCase,
        onStockChanged: () {
          stockReloadCount++;
        },
      );
    });

    tearDown(() {
      viewModel.dispose();
    });

    test('inicia vacío, sin filtro activo y con lista inmutable', () {
      expect(viewModel.consumos, isEmpty);
      expect(viewModel.isEmpty, isTrue);
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.activeReparacionId, isNull);
      expect(viewModel.errorMessage, isNull);
      expect(
        () => viewModel.consumos.add(consumo1),
        throwsUnsupportedError,
      );
    });

    test('loadConsumos carga global y filtrado por reparacionId', () async {
      when(
        () => repository.getConsumos(reparacionId: null),
      ).thenAnswer((_) async => [consumo1, consumo2]);
      when(
        () => repository.getConsumos(reparacionId: 10),
      ).thenAnswer((_) async => [consumo1]);

      await viewModel.loadConsumos();
      expect(viewModel.activeReparacionId, isNull);
      expect(viewModel.consumos, [consumo1, consumo2]);
      expect(viewModel.consumosForReparacion(10), [consumo1]);
      expect(viewModel.isEmpty, isFalse);

      await viewModel.loadConsumos(reparacionId: 10);
      expect(viewModel.activeReparacionId, 10);
      expect(viewModel.consumos, [consumo1]);
    });

    test('loadConsumos deduplica peticiones concurrentes con igual filtro y descarta respuestas obsoletas', () async {
      final firstCompleter = Completer<List<ConsumoComponente>>();
      when(
        () => repository.getConsumos(reparacionId: 10),
      ).thenAnswer((_) => firstCompleter.future);

      final f1 = viewModel.loadConsumos(reparacionId: 10);
      final f2 = viewModel.loadConsumos(reparacionId: 10);

      firstCompleter.complete([consumo1]);
      await Future.wait([f1, f2]);
      verify(() => repository.getConsumos(reparacionId: 10)).called(1);

      final staleCompleter = Completer<List<ConsumoComponente>>();
      final newerCompleter = Completer<List<ConsumoComponente>>();
      when(
        () => repository.getConsumos(reparacionId: null),
      ).thenAnswer((_) => staleCompleter.future);
      when(
        () => repository.getConsumos(reparacionId: 20),
      ).thenAnswer((_) => newerCompleter.future);

      final staleLoad = viewModel.loadConsumos();
      final newerLoad = viewModel.loadConsumos(reparacionId: 20);

      newerCompleter.complete([consumo2]);
      staleCompleter.complete([consumo1, consumo2]);
      await Future.wait([staleLoad, newerLoad]);

      expect(viewModel.activeReparacionId, 20);
      expect(viewModel.consumos, [consumo2]);
      expect(viewModel.isLoading, isFalse);
    });

    test('loadConsumos captura AppFailure y errores de red', () async {
      when(
        () => repository.getConsumos(reparacionId: null),
      ).thenThrow(const AppFailure('No se pudieron cargar los consumos.'));

      await viewModel.loadConsumos();
      expect(viewModel.isLoading, isFalse);
      expect(viewModel.errorMessage, 'No se pudieron cargar los consumos.');

      when(
        () => repository.getConsumos(reparacionId: null),
      ).thenThrow(const SocketException('Connection refused'));

      await viewModel.loadConsumos();
      expect(
        viewModel.errorMessage,
        'No hay conexión a internet. Verifica tu red e intenta nuevamente.',
      );
    });

    test('registrarConsumo agrega al inicio, recarga stock y respeta filtro activo', () async {
      when(
        () => useCase(
          reparacion: reparacion10,
          componente: componente5,
          cantidad: 2,
          notas: 'Etapa puente H',
        ),
      ).thenAnswer((_) async => consumo1);

      final ok = await viewModel.registrarConsumo(
        reparacion: reparacion10,
        componente: componente5,
        cantidad: 2,
        notas: 'Etapa puente H',
      );

      expect(ok, isTrue);
      expect(viewModel.consumos, [consumo1]);
      expect(stockReloadCount, 1);
      expect(viewModel.errorMessage, isNull);

      // Con filtro de otra reparación, no contamina la vista actual pero sí recarga stock.
      when(
        () => repository.getConsumos(reparacionId: 20),
      ).thenAnswer((_) async => [consumo2]);
      await viewModel.loadConsumos(reparacionId: 20);

      final okFiltered = await viewModel.registrarConsumo(
        reparacion: reparacion10,
        componente: componente5,
        cantidad: 2,
        notas: 'Etapa puente H',
      );

      expect(okFiltered, isTrue);
      expect(viewModel.consumos, [consumo2]);
      expect(stockReloadCount, 2);
    });

    test('registrarConsumo mantiene éxito aunque falle el callback onStockChanged', () async {
      final failingReloadVm = TransaccionesViewModel(
        repository: repository,
        registrarConsumoUseCase: useCase,
        onStockChanged: () => throw Exception('Error al recargar inventario'),
      );
      addTearDown(failingReloadVm.dispose);

      when(
        () => useCase(
          reparacion: reparacion10,
          componente: componente5,
          cantidad: 2,
          notas: '',
        ),
      ).thenAnswer((_) async => consumo1);

      final ok = await failingReloadVm.registrarConsumo(
        reparacion: reparacion10,
        componente: componente5,
        cantidad: 2,
      );

      expect(ok, isTrue);
      expect(failingReloadVm.consumos, [consumo1]);
      expect(failingReloadVm.errorMessage, isNull);
    });

    test('registrarConsumo expone AppFailure sin recargar stock y evita doble guardado', () async {
      final completer = Completer<ConsumoComponente>();
      when(
        () => useCase(
          reparacion: any(named: 'reparacion'),
          componente: any(named: 'componente'),
          cantidad: any(named: 'cantidad'),
          notas: any(named: 'notas'),
        ),
      ).thenAnswer((_) => completer.future);

      final firstSave = viewModel.registrarConsumo(
        reparacion: reparacion10,
        componente: componente5,
        cantidad: 1,
      );
      expect(viewModel.isSaving, isTrue);
      expect(
        await viewModel.registrarConsumo(
          reparacion: reparacion10,
          componente: componente5,
          cantidad: 1,
        ),
        isFalse,
      );

      completer.completeError(
        const AppFailure('Stock insuficiente para IGBT FGA25N120.'),
      );
      final failed = await firstSave;

      expect(failed, isFalse);
      expect(viewModel.isSaving, isFalse);
      expect(viewModel.errorMessage, 'Stock insuficiente para IGBT FGA25N120.');
      expect(stockReloadCount, 0);
    });

    test('eliminarConsumo remueve registro y recarga stock; conserva si falla', () async {
      when(
        () => repository.getConsumos(reparacionId: null),
      ).thenAnswer((_) async => [consumo1, consumo2]);
      await viewModel.loadConsumos();

      when(() => repository.eliminarConsumo(1)).thenAnswer((_) async {});

      final ok = await viewModel.eliminarConsumo(1);
      expect(ok, isTrue);
      expect(viewModel.consumos, [consumo2]);
      expect(stockReloadCount, 1);

      when(
        () => repository.eliminarConsumo(2),
      ).thenThrow(const AppFailure('No se pudo revertir el consumo.'));

      final failed = await viewModel.eliminarConsumo(2);
      expect(failed, isFalse);
      expect(viewModel.consumos, [consumo2]);
      expect(stockReloadCount, 1);
      expect(viewModel.errorMessage, 'No se pudo revertir el consumo.');

      viewModel.clearError();
      expect(viewModel.errorMessage, isNull);
    });
  });
}
