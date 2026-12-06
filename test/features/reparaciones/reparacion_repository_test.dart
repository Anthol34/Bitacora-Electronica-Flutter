import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/data/supabase_reparacion_repository.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/data/supabase_reparacion_service.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class MockSupabaseReparacionService extends Mock
    implements SupabaseReparacionService {}

void main() {
  final fechaIngreso = DateTime.utc(2026, 12, 1, 10, 30);

  final reparacionBase = Reparacion(
    id: 1,
    equipo: 'Fuente Conmutada Industrial',
    marcaModelo: 'Mean Well LRS-350-24',
    fallaReportada: 'No entrega 24V DC en salida',
    diagnostico: 'MOSFET primario en corto',
    medicionesTecnicas: 'Q1 D-S = 0.4 Ω',
    estado: 'En Diagnóstico',
    costoEstimado: 38.50,
    fechaIngreso: fechaIngreso,
    createdBy: 'tecnico-uuid-1',
  );

  final nuevaReparacion = Reparacion(
    equipo: 'Amplificador Estéreo',
    marcaModelo: 'Yamaha A-S301',
    fallaReportada: 'Entra en modo protección al encender',
    estado: 'Pendiente',
    costoEstimado: 65.00,
  );

  group('SupabaseReparacionRepository', () {
    late MockSupabaseReparacionService service;
    late SupabaseReparacionRepository repository;

    setUp(() {
      service = MockSupabaseReparacionService();
      repository = SupabaseReparacionRepository(service);
    });

    test('getReparaciones retorna la lista entregada por el servicio', () async {
      when(
        () => service.getReparaciones(),
      ).thenAnswer((_) async => [reparacionBase]);

      final result = await repository.getReparaciones();

      expect(result, [reparacionBase]);
      verify(() => service.getReparaciones()).called(1);
    });

    test('getReparacionById retorna la reparación cuando existe y null si no', () async {
      when(
        () => service.getReparacionById(1),
      ).thenAnswer((_) async => reparacionBase);
      when(() => service.getReparacionById(999)).thenAnswer((_) async => null);

      final found = await repository.getReparacionById(1);
      final missing = await repository.getReparacionById(999);

      expect(found, reparacionBase);
      expect(missing, isNull);
      verify(() => service.getReparacionById(1)).called(1);
      verify(() => service.getReparacionById(999)).called(1);
    });

    test('createReparacion delega al servicio y retorna el registro creado', () async {
      final creada = nuevaReparacion.copyWith(id: 10, fechaIngreso: fechaIngreso);
      when(
        () => service.createReparacion(nuevaReparacion),
      ).thenAnswer((_) async => creada);

      final result = await repository.createReparacion(nuevaReparacion);

      expect(result.id, 10);
      expect(result.equipo, 'Amplificador Estéreo');
      verify(() => service.createReparacion(nuevaReparacion)).called(1);
    });

    test('updateReparacion actualiza cuando tiene id y falla si id es null', () async {
      final actualizada = reparacionBase.copyWith(estado: 'Terminado');
      when(
        () => service.updateReparacion(actualizada),
      ).thenAnswer((_) async => actualizada);

      final result = await repository.updateReparacion(actualizada);
      expect(result.estado, 'Terminado');
      verify(() => service.updateReparacion(actualizada)).called(1);

      await expectLater(
        () => repository.updateReparacion(nuevaReparacion),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'missing_id'),
        ),
      );
      verifyNever(() => service.updateReparacion(nuevaReparacion));
    });

    test('deleteReparacion delega la eliminación por id al servicio', () async {
      when(() => service.deleteReparacion(1)).thenAnswer((_) async {});

      await repository.deleteReparacion(1);

      verify(() => service.deleteReparacion(1)).called(1);
    });

    test('mapea PostgrestException de RLS (42501) a AppFailure legible', () async {
      when(() => service.getReparaciones()).thenThrow(
        const PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        ),
      );

      await expectLater(
        repository.getReparaciones,
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', '42501')
              .having(
                (e) => e.message,
                'message',
                'No tienes permisos para esta operación. Inicia sesión nuevamente.',
              ),
        ),
      );
    });

    test('mapea PostgrestException CHECK (23514) a AppFailure', () async {
      when(() => service.createReparacion(nuevaReparacion)).thenThrow(
        const PostgrestException(
          message: 'violates check constraint',
          code: '23514',
        ),
      );

      await expectLater(
        () => repository.createReparacion(nuevaReparacion),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', '23514'),
        ),
      );
    });

    test('mapea SocketException a AppFailure de red', () async {
      when(
        () => service.getReparaciones(),
      ).thenThrow(const SocketException('Failed host lookup'));

      await expectLater(
        repository.getReparaciones,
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

    test('mapea TimeoutException a AppFailure de timeout', () async {
      when(
        () => service.deleteReparacion(1),
      ).thenThrow(TimeoutException('Request timed out'));

      await expectLater(
        () => repository.deleteReparacion(1),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'timeout'),
        ),
      );
    });
  });
}
