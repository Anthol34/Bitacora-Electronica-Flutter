import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/data/supabase_transaccion_repository.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/data/supabase_transaccion_service.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/consumo_componente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class MockSupabaseTransaccionService extends Mock
    implements SupabaseTransaccionService {}

void main() {
  final fechaAsignacion = DateTime.utc(2026, 12, 2, 15, 0);

  const reparacionRelacionada = Reparacion(
    id: 1,
    equipo: 'Fuente Conmutada Industrial',
    marcaModelo: 'Mean Well LRS-350-24',
    fallaReportada: 'No entrega 24V DC',
    estado: 'En Diagnóstico',
    costoEstimado: 38.50,
  );

  const componenteRelacionado = Componente(
    id: 4,
    nombre: 'MOSFET IRFZ44N',
    categoria: 'Semiconductores',
    cantidadStock: 16,
    ubicacionTaller: 'Gaveta A-01',
    precioUnitario: 1.45,
  );

  final consumoBase = ConsumoComponente(
    id: 100,
    reparacionId: 1,
    componenteId: 4,
    cantidadUtilizada: 2,
    precioUnitarioMomento: 1.45,
    notasInstalacion: 'Reemplazo en etapa primaria Q1 y Q2',
    tecnicoId: 'tecnico-uuid-1',
    fechaAsignacion: fechaAsignacion,
    reparacion: reparacionRelacionada,
    componente: componenteRelacionado,
  );

  group('SupabaseTransaccionRepository', () {
    late MockSupabaseTransaccionService service;
    late SupabaseTransaccionRepository repository;

    setUp(() {
      service = MockSupabaseTransaccionService();
      repository = SupabaseTransaccionRepository(service);
    });

    test('getConsumos consulta todos los consumos o filtra por reparacionId', () async {
      when(
        () => service.getConsumos(reparacionId: null),
      ).thenAnswer((_) async => [consumoBase]);
      when(
        () => service.getConsumos(reparacionId: 1),
      ).thenAnswer((_) async => [consumoBase]);

      final todos = await repository.getConsumos();
      final filtrados = await repository.getConsumos(reparacionId: 1);

      expect(todos, [consumoBase]);
      expect(filtrados, [consumoBase]);
      expect(filtrados.first.subtotal, closeTo(2.90, 0.001));
      expect(filtrados.first.equipoNombre, 'Fuente Conmutada Industrial');
      expect(filtrados.first.componenteNombre, 'MOSFET IRFZ44N');
      verify(() => service.getConsumos(reparacionId: null)).called(1);
      verify(() => service.getConsumos(reparacionId: 1)).called(1);
    });

    test('getConsumoById retorna el consumo cuando existe y null si no', () async {
      when(
        () => service.getConsumoById(100),
      ).thenAnswer((_) async => consumoBase);
      when(() => service.getConsumoById(999)).thenAnswer((_) async => null);

      expect(await repository.getConsumoById(100), consumoBase);
      expect(await repository.getConsumoById(999), isNull);
      verify(() => service.getConsumoById(100)).called(1);
      verify(() => service.getConsumoById(999)).called(1);
    });

    test('registrarConsumo invoca la RPC y retorna el consumo creado', () async {
      when(
        () => service.registrarConsumo(
          reparacionId: 1,
          componenteId: 4,
          cantidad: 2,
          notas: 'Reemplazo en etapa primaria Q1 y Q2',
        ),
      ).thenAnswer((_) async => consumoBase);

      final result = await repository.registrarConsumo(
        reparacionId: 1,
        componenteId: 4,
        cantidad: 2,
        notas: 'Reemplazo en etapa primaria Q1 y Q2',
      );

      expect(result, consumoBase);
      expect(result.precioUnitarioMomento, 1.45);
      verify(
        () => service.registrarConsumo(
          reparacionId: 1,
          componenteId: 4,
          cantidad: 2,
          notas: 'Reemplazo en etapa primaria Q1 y Q2',
        ),
      ).called(1);
    });

    test('eliminarConsumo delega al servicio RPC de reversión de stock', () async {
      when(() => service.eliminarConsumo(100)).thenAnswer((_) async {});

      await repository.eliminarConsumo(100);

      verify(() => service.eliminarConsumo(100)).called(1);
    });

    test('mapea error P0001 de stock insuficiente desde RPC a AppFailure', () async {
      const rpcErrorMessage =
          'Stock insuficiente para MOSFET IRFZ44N (disponible: 2, solicitado: 5)';
      when(
        () => service.registrarConsumo(
          reparacionId: 1,
          componenteId: 4,
          cantidad: 5,
          notas: '',
        ),
      ).thenThrow(
        const PostgrestException(message: rpcErrorMessage, code: 'P0001'),
      );

      await expectLater(
        () => repository.registrarConsumo(
          reparacionId: 1,
          componenteId: 4,
          cantidad: 5,
        ),
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', 'P0001')
              .having((e) => e.message, 'message', rpcErrorMessage),
        ),
      );
    });

    test('mapea error RLS (42501) al eliminar consumo a AppFailure', () async {
      when(() => service.eliminarConsumo(100)).thenThrow(
        const PostgrestException(
          message: 'permission denied for function eliminar_consumo_componente',
          code: '42501',
        ),
      );

      await expectLater(
        () => repository.eliminarConsumo(100),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });

    test('mapea SocketException a AppFailure de red', () async {
      when(
        () => service.getConsumos(reparacionId: null),
      ).thenThrow(const SocketException('Failed host lookup'));

      await expectLater(
        () => repository.getConsumos(),
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', 'network_error')
              .having(
                (e) => e.message,
                'message',
                'No hay conexión a internet. Verifica tu red e intenta nuevamente.',
              ),
        ),
      );
    });

    test('mapea TimeoutException y FormatException a AppFailure', () async {
      when(
        () => service.registrarConsumo(
          reparacionId: 1,
          componenteId: 4,
          cantidad: 1,
          notas: '',
        ),
      ).thenThrow(TimeoutException('Timed out'));

      await expectLater(
        () => repository.registrarConsumo(
          reparacionId: 1,
          componenteId: 4,
          cantidad: 1,
        ),
        throwsA(isA<AppFailure>().having((e) => e.code, 'code', 'timeout')),
      );

      when(
        () => service.getConsumoById(100),
      ).thenThrow(const FormatException('Invalid response'));

      await expectLater(
        () => repository.getConsumoById(100),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'format_error'),
        ),
      );
    });
  });
}
