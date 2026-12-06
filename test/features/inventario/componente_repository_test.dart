import 'dart:async';
import 'dart:io';

import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/inventario/data/supabase_componente_repository.dart';
import 'package:bitacora_electronica_flutter/features/inventario/data/supabase_componente_service.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

class MockSupabaseComponenteService extends Mock
    implements SupabaseComponenteService {}

void main() {
  final fechaRegistro = DateTime.utc(2026, 12, 1, 9, 0);

  final componenteBase = Componente(
    id: 4,
    nombre: 'MOSFET IRFZ44N',
    categoria: 'Semiconductores',
    especificacionTecnica: 'Canal N, 55V, 49A, TO-220',
    cantidadStock: 18,
    ubicacionTaller: 'Gaveta A-01',
    precioUnitario: 1.45,
    fechaRegistro: fechaRegistro,
  );

  const nuevoComponente = Componente(
    nombre: 'Capacitor Electrolítico 1000uF 35V',
    categoria: 'Pasivos',
    especificacionTecnica: 'Low ESR 105 °C',
    cantidadStock: 32,
    ubicacionTaller: 'Gaveta B-01',
    precioUnitario: 0.75,
  );

  group('SupabaseComponenteRepository', () {
    late MockSupabaseComponenteService service;
    late SupabaseComponenteRepository repository;

    setUp(() {
      service = MockSupabaseComponenteService();
      repository = SupabaseComponenteRepository(service);
    });

    test('getComponentes retorna el inventario del servicio', () async {
      when(
        () => service.getComponentes(),
      ).thenAnswer((_) async => [componenteBase]);

      final result = await repository.getComponentes();

      expect(result, [componenteBase]);
      verify(() => service.getComponentes()).called(1);
    });

    test('getComponenteById retorna el componente o null si no existe', () async {
      when(
        () => service.getComponenteById(4),
      ).thenAnswer((_) async => componenteBase);
      when(() => service.getComponenteById(404)).thenAnswer((_) async => null);

      expect(await repository.getComponenteById(4), componenteBase);
      expect(await repository.getComponenteById(404), isNull);
      verify(() => service.getComponenteById(4)).called(1);
      verify(() => service.getComponenteById(404)).called(1);
    });

    test('createComponente delega al servicio y devuelve el creado', () async {
      final creado = nuevoComponente.copyWith(id: 12, fechaRegistro: fechaRegistro);
      when(
        () => service.createComponente(nuevoComponente),
      ).thenAnswer((_) async => creado);

      final result = await repository.createComponente(nuevoComponente);

      expect(result.id, 12);
      expect(result.cantidadStock, 32);
      verify(() => service.createComponente(nuevoComponente)).called(1);
    });

    test('updateComponente actualiza con id válido y rechaza si id es null', () async {
      final actualizado = componenteBase.copyWith(cantidadStock: 15);
      when(
        () => service.updateComponente(actualizado),
      ).thenAnswer((_) async => actualizado);

      final result = await repository.updateComponente(actualizado);
      expect(result.cantidadStock, 15);
      verify(() => service.updateComponente(actualizado)).called(1);

      await expectLater(
        () => repository.updateComponente(nuevoComponente),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'missing_id'),
        ),
      );
      verifyNever(() => service.updateComponente(nuevoComponente));
    });

    test('deleteComponente delega al servicio', () async {
      when(() => service.deleteComponente(4)).thenAnswer((_) async {});

      await repository.deleteComponente(4);

      verify(() => service.deleteComponente(4)).called(1);
    });

    test('mapea PostgrestException FK (23503) al eliminar componente en uso', () async {
      when(() => service.deleteComponente(4)).thenThrow(
        const PostgrestException(
          message: 'update or delete on table "componentes" violates foreign key constraint',
          code: '23503',
        ),
      );

      await expectLater(
        () => repository.deleteComponente(4),
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', '23503')
              .having(
                (e) => e.message,
                'message',
                'No se puede completar la operación porque el registro está vinculado a otros datos.',
              ),
        ),
      );
    });

    test('mapea SocketException a AppFailure de red', () async {
      when(
        () => service.getComponentes(),
      ).thenThrow(const SocketException('Network is unreachable'));

      await expectLater(
        repository.getComponentes,
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'network_error'),
        ),
      );
    });

    test('mapea TimeoutException a AppFailure de timeout', () async {
      when(
        () => service.createComponente(nuevoComponente),
      ).thenThrow(TimeoutException('Timeout'));

      await expectLater(
        () => repository.createComponente(nuevoComponente),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'timeout'),
        ),
      );
    });
  });
}
