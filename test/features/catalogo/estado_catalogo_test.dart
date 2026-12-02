import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potro_mapa/features/catalogo/data/catalogo_local.dart';
import 'package:potro_mapa/features/catalogo/data/snapshot_catalogo.dart';
import 'package:potro_mapa/features/catalogo/presentation/catalogo_providers.dart';

import 'catalogo_fixture.dart';

class AlmacenDePrueba implements AlmacenCatalogo {
  final inicial = Completer<VersionCatalogo>();
  int preparaciones = 0;
  int instalaciones = 0;
  Object? fallo;

  @override
  Future<VersionCatalogo> preparar() {
    preparaciones++;
    return inicial.future;
  }

  @override
  Future<VersionCatalogo> instalar(SnapshotCatalogo snapshot) async {
    instalaciones++;
    if (fallo case final error?) throw error;
    return (
      version: snapshot.version,
      actualizadoEn: DateTime.utc(2026, 12, 2),
    );
  }
}

void main() {
  final versionInicial = (version: 3, actualizadoEn: DateTime.utc(2026, 12, 1));

  test(
    'preparación única y catálogo visible mientras espera la publicación',
    () async {
      final almacen = AlmacenDePrueba();
      final remoto = Completer<SnapshotCatalogo>();
      final consultado = Completer<void>();
      final container = ProviderContainer(
        overrides: [
          almacenCatalogoProvider.overrideWithValue(almacen),
          fuenteCatalogoProvider.overrideWithValue(() {
            consultado.complete();
            return remoto.future;
          }),
        ],
      );
      addTearDown(container.dispose);

      final gestor = container.read(estadoCatalogoProvider.notifier);
      final operativo = gestor.actualizar();
      expect(gestor.actualizar(), same(operativo));
      expect(
        container.read(estadoCatalogoProvider).fase,
        FaseCatalogo.preparando,
      );
      expect(almacen.preparaciones, 1);
      almacen.inicial.complete(versionInicial);
      await consultado.future;
      expect(
        container.read(estadoCatalogoProvider).fase,
        FaseCatalogo.actualizando,
      );
      expect(container.read(estadoCatalogoProvider).local, versionInicial);
      expect(container.read(revisionCatalogoProvider), 0);
      remoto.complete(snapshotPrueba(4));
      await operativo;
      expect(container.read(estadoCatalogoProvider).local!.version, 4);
      expect(container.read(revisionCatalogoProvider), 1);
      expect(almacen.instalaciones, 1);
      await gestor.actualizar();
      expect(almacen.instalaciones, 1);
    },
  );

  test('sin fuente, prepara y mantiene el catálogo local', () async {
    final almacen = AlmacenDePrueba()..inicial.complete(versionInicial);
    final container = ProviderContainer(
      overrides: [
        almacenCatalogoProvider.overrideWithValue(almacen),
        fuenteCatalogoProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
    await container.read(estadoCatalogoProvider.notifier).actualizar();
    final estado = container.read(estadoCatalogoProvider);
    expect(estado.fase, FaseCatalogo.disponible);
    expect(estado.local, versionInicial);
    expect(estado.falloActualizacion, isFalse);
  });

  test(
    'conserva la versión ante error, downgrade y transacción fallida',
    () async {
      final almacen = AlmacenDePrueba()..inicial.complete(versionInicial);
      var intento = 0;
      final container = ProviderContainer(
        overrides: [
          almacenCatalogoProvider.overrideWithValue(almacen),
          fuenteCatalogoProvider.overrideWithValue(() async {
            intento++;
            if (intento == 1)
              throw const FormatException('publicación incompleta');
            return snapshotPrueba(intento == 2 ? 2 : 4);
          }),
        ],
      );
      addTearDown(container.dispose);
      final gestor = container.read(estadoCatalogoProvider.notifier);
      await gestor.actualizar();
      expect(container.read(estadoCatalogoProvider).local, versionInicial);
      expect(container.read(estadoCatalogoProvider).falloActualizacion, isTrue);
      await gestor.actualizar(manual: true);
      expect(container.read(estadoCatalogoProvider).local, versionInicial);
      expect(almacen.instalaciones, 0);
      almacen.fallo = StateError('el disco rechazó la transacción');
      await gestor.actualizar(manual: true);
      expect(container.read(estadoCatalogoProvider).local, versionInicial);
      expect(container.read(estadoCatalogoProvider).falloActualizacion, isTrue);
      expect(container.read(revisionCatalogoProvider), 0);
    },
  );

  test('distingue ausencia de catálogo válido del fallo remoto', () async {
    final almacen = AlmacenDePrueba();
    final container = ProviderContainer(
      overrides: [
        almacenCatalogoProvider.overrideWithValue(almacen),
        fuenteCatalogoProvider.overrideWithValue(
          () async =>
              throw StateError('No se debe consultar sin catálogo inicial'),
        ),
      ],
    );
    addTearDown(container.dispose);
    final pendiente = container
        .read(estadoCatalogoProvider.notifier)
        .actualizar();
    almacen.inicial.completeError(
      const FormatException('snapshot inicial inválido'),
    );
    await pendiente;
    final estado = container.read(estadoCatalogoProvider);
    expect(estado.fase, FaseCatalogo.sinCatalogo);
    expect(estado.local, isNull);
    expect(estado.falloActualizacion, isFalse);
  });
}
