import 'package:bitacora_electronica_flutter/core/errors/app_failure.dart';
import 'package:bitacora_electronica_flutter/features/inventario/domain/componente.dart';
import 'package:bitacora_electronica_flutter/features/reparaciones/domain/reparacion.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/consumo_componente.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/registrar_consumo_use_case.dart';
import 'package:bitacora_electronica_flutter/features/transacciones/domain/transaccion_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTransaccionRepository extends Mock implements TransaccionRepository {}

void main() {
  final reparacionActiva = Reparacion(
    id: 10,
    equipo: 'Fuente Industrial',
    marcaModelo: 'Mean Well 24V',
    fallaReportada: 'Sin salida',
    estado: 'En Diagnóstico',
  );

  final reparacionTerminada = reparacionActiva.copyWith(estado: 'Terminado');

  const componenteConStock = Componente(
    id: 5,
    nombre: 'MOSFET IRF540N',
    categoria: 'Semiconductores',
    cantidadStock: 4,
    precioUnitario: 2.50,
  );

  final consumoEsperado = ConsumoComponente(
    id: 99,
    reparacionId: 10,
    componenteId: 5,
    cantidadUtilizada: 2,
    precioUnitarioMomento: 2.50,
    notasInstalacion: 'Reemplazo Q1 y Q2',
    reparacion: reparacionActiva,
    componente: componenteConStock,
  );

  group('RegistrarConsumoUseCase', () {
    late MockTransaccionRepository repository;
    late RegistrarConsumoUseCase useCase;

    setUp(() {
      repository = MockTransaccionRepository();
      useCase = RegistrarConsumoUseCase(repository);
    });

    test('registra consumo cuando estado, stock y cantidad son válidos', () async {
      when(
        () => repository.registrarConsumo(
          reparacionId: 10,
          componenteId: 5,
          cantidad: 2,
          notas: 'Reemplazo Q1 y Q2',
        ),
      ).thenAnswer((_) async => consumoEsperado);

      final result = await useCase(
        reparacion: reparacionActiva,
        componente: componenteConStock,
        cantidad: 2,
        notas: '  Reemplazo Q1 y Q2  ',
      );

      expect(result, consumoEsperado);
      verify(
        () => repository.registrarConsumo(
          reparacionId: 10,
          componenteId: 5,
          cantidad: 2,
          notas: 'Reemplazo Q1 y Q2',
        ),
      ).called(1);
    });

    test('permite consumir exactamente todo el stock disponible', () async {
      when(
        () => repository.registrarConsumo(
          reparacionId: 10,
          componenteId: 5,
          cantidad: 4,
          notas: '',
        ),
      ).thenAnswer((_) async => consumoEsperado.copyWith(cantidadUtilizada: 4));

      final result = await useCase(
        reparacion: reparacionActiva,
        componente: componenteConStock,
        cantidad: 4,
      );

      expect(result.cantidadUtilizada, 4);
      verify(
        () => repository.registrarConsumo(
          reparacionId: 10,
          componenteId: 5,
          cantidad: 4,
          notas: '',
        ),
      ).called(1);
    });

    test('rechaza reparación sin id antes de invocar al repositorio', () async {
      const reparacionSinId = Reparacion(
        equipo: 'Multímetro',
        marcaModelo: 'Fluke 87V',
        fallaReportada: 'Fusible abierto',
        estado: 'Pendiente',
      );

      await expectLater(
        () => useCase(
          reparacion: reparacionSinId,
          componente: componenteConStock,
          cantidad: 1,
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'invalid_reparacion'),
        ),
      );

      verifyNever(
        () => repository.registrarConsumo(
          reparacionId: any(named: 'reparacionId'),
          componenteId: any(named: 'componenteId'),
          cantidad: any(named: 'cantidad'),
          notas: any(named: 'notas'),
        ),
      );
    });

    test('rechaza asignación cuando la reparación está en estado Terminado', () async {
      await expectLater(
        () => useCase(
          reparacion: reparacionTerminada,
          componente: componenteConStock,
          cantidad: 1,
        ),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.code,
            'code',
            'reparacion_terminada',
          ),
        ),
      );

      verifyNever(
        () => repository.registrarConsumo(
          reparacionId: any(named: 'reparacionId'),
          componenteId: any(named: 'componenteId'),
          cantidad: any(named: 'cantidad'),
          notas: any(named: 'notas'),
        ),
      );
    });

    test('rechaza componente sin id antes de invocar al repositorio', () async {
      const componenteSinId = Componente(
        nombre: 'Fusible 10A',
        categoria: 'Protección',
        cantidadStock: 10,
      );

      await expectLater(
        () => useCase(
          reparacion: reparacionActiva,
          componente: componenteSinId,
          cantidad: 1,
        ),
        throwsA(
          isA<AppFailure>().having((e) => e.code, 'code', 'invalid_componente'),
        ),
      );

      verifyNever(
        () => repository.registrarConsumo(
          reparacionId: any(named: 'reparacionId'),
          componenteId: any(named: 'componenteId'),
          cantidad: any(named: 'cantidad'),
          notas: any(named: 'notas'),
        ),
      );
    });

    test('rechaza cantidad menor o igual a cero', () async {
      for (final cantidadInvalida in [0, -3]) {
        await expectLater(
          () => useCase(
            reparacion: reparacionActiva,
            componente: componenteConStock,
            cantidad: cantidadInvalida,
          ),
          throwsA(
            isA<AppFailure>().having((e) => e.code, 'code', 'invalid_quantity'),
          ),
        );
      }

      verifyNever(
        () => repository.registrarConsumo(
          reparacionId: any(named: 'reparacionId'),
          componenteId: any(named: 'componenteId'),
          cantidad: any(named: 'cantidad'),
          notas: any(named: 'notas'),
        ),
      );
    });

    test('rechaza cuando el stock disponible es menor que la cantidad solicitada', () async {
      await expectLater(
        () => useCase(
          reparacion: reparacionActiva,
          componente: componenteConStock,
          cantidad: 5,
        ),
        throwsA(
          isA<AppFailure>()
              .having((e) => e.code, 'code', 'insufficient_stock')
              .having(
                (e) => e.message,
                'message',
                contains('Stock insuficiente para MOSFET IRF540N'),
              ),
        ),
      );

      verifyNever(
        () => repository.registrarConsumo(
          reparacionId: any(named: 'reparacionId'),
          componenteId: any(named: 'componenteId'),
          cantidad: any(named: 'cantidad'),
          notas: any(named: 'notas'),
        ),
      );
    });

    test('propaga AppFailure proveniente del repositorio remoto', () async {
      when(
        () => repository.registrarConsumo(
          reparacionId: 10,
          componenteId: 5,
          cantidad: 1,
          notas: '',
        ),
      ).thenThrow(const AppFailure('Error de red al confirmar RPC.'));

      await expectLater(
        () => useCase(
          reparacion: reparacionActiva,
          componente: componenteConStock,
          cantidad: 1,
        ),
        throwsA(
          isA<AppFailure>().having(
            (e) => e.message,
            'message',
            'Error de red al confirmar RPC.',
          ),
        ),
      );
    });
  });
}
