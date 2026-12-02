import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;
import 'package:potro_mapa/features/busqueda/presentation/viewmodels/busqueda_viewmodel.dart';
import 'package:potro_mapa/features/catalogo/data/catalogo_local.dart';
import 'package:potro_mapa/features/catalogo/data/snapshot_catalogo.dart';
import 'package:potro_mapa/features/catalogo/presentation/catalogo_providers.dart';
import 'package:potro_mapa/features/espacio/presentation/viewmodels/espacio_viewmodel.dart';
import 'package:potro_mapa/features/mapa/data/offline/offline_database.dart';
import 'package:potro_mapa/features/mapa/data/routing/accesos_ruta.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';
import 'package:sqflite/sqflite.dart';

import '../test/features/catalogo/catalogo_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory laboratorio;
  late String ruta;

  setUp(() async {
    laboratorio = await Directory.systemTemp.createTemp('potro_catalogo_test_');
    ruta = p.join(laboratorio.path, 'test.db');
    addTearDown(() => laboratorio.delete(recursive: true));
  });

  Future<SnapshotCatalogo> leerSnapshotEmpaquetado() async =>
      SnapshotCatalogo.decodificar(
        await rootBundle.loadString('assets/catalogo/inicial.json'),
      );

  testWidgets('importa el catálogo empaquetado sin consultar una fuente', (
    _,
  ) async {
    final base = await OfflineDatabase.abrir(ruta);
    addTearDown(base.close);
    var lecturas = 0;
    final catalogo = CatalogoLocal(() async => base, () async {
      lecturas++;
      return leerSnapshotEmpaquetado();
    });
    final preparacion = catalogo.preparar();
    expect(catalogo.preparar(), same(preparacion));
    final container = ProviderContainer(
      overrides: [
        catalogoLocalProvider.overrideWithValue(catalogo),
        fuenteCatalogoProvider.overrideWithValue(null),
      ],
    );
    addTearDown(container.dispose);
    await container.read(estadoCatalogoProvider.notifier).actualizar();
    expect(lecturas, 1);
    expect(container.read(estadoCatalogoProvider).local!.version, 1);
    final edificios = await container.read(mapaViewModelProvider.future);
    final biblioteca = edificios.singleWhere((e) => e.codigo == 'BIB-01');
    expect(edificios, hasLength(7));
    final pisos = pisosEdificioProvider(biblioteca.id);
    final suscripcion = container.listen(pisos, (_, _) {});
    addTearDown(suscripcion.close);
    expect(await container.read(pisos.future), hasLength(2));
    final accesos = leerAccesosRuta(
      await rootBundle.loadString('assets/geo/access_points.geojson'),
    );
    expect(resolverAcceso(edificios, accesos, biblioteca.id), isNull);
  });

  testWidgets('migra v1 y conserva nodos y aristas previos', (_) async {
    final v1 = await openDatabase(
      ruta,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
        CREATE TABLE nodos_navegacion (
          id TEXT PRIMARY KEY, edificio_id TEXT NOT NULL, piso_id TEXT NOT NULL,
          lat REAL NOT NULL, lng REAL NOT NULL, tipo_nodo TEXT NOT NULL,
          accesible INTEGER NOT NULL
        )
      ''');
        await db.execute('''
        CREATE TABLE aristas_navegacion (
          id TEXT PRIMARY KEY, nodo_origen TEXT NOT NULL, nodo_destino TEXT NOT NULL,
          distancia_metros REAL NOT NULL, tiempo_camino_segundos INTEGER NOT NULL,
          accesible INTEGER NOT NULL, escaleras INTEGER NOT NULL
        )
      ''');
        await db.execute(
          "INSERT INTO nodos_navegacion VALUES ('n','e','p',19.98,-98.68,'paso',1)",
        );
        await db.execute(
          "INSERT INTO aristas_navegacion VALUES ('a','n','n',1,1,1,0)",
        );
      },
    );
    await v1.close();
    final base = await OfflineDatabase.abrir(ruta);
    addTearDown(base.close);
    final catalogo = CatalogoLocal(() async => base, leerSnapshotEmpaquetado);
    await catalogo.preparar();
    expect(await base.getVersion(), 2);
    expect((await base.query('nodos_navegacion')).single['id'], 'n');
    expect((await base.query('aristas_navegacion')).single['id'], 'a');
    expect(await base.rawQuery('PRAGMA foreign_keys'), [
      {'foreign_keys': 1},
    ]);
  });

  testWidgets('busca y consulta fichas locales con los proveedores de la app', (
    _,
  ) async {
    final base = await OfflineDatabase.abrir(ruta);
    addTearDown(base.close);
    final catalogo = CatalogoLocal(
      () async => base,
      () async => snapshotPrueba(1),
    );
    final container = ProviderContainer(
      overrides: [catalogoLocalProvider.overrideWithValue(catalogo)],
    );
    addTearDown(container.dispose);
    final buscar = container.read(busquedaRepositoryProvider).buscarEspacios;
    for (final termino in [
      'ÓPT',
      'laser',
      'LAB-01',
      'PRUEBA LASER',
      'anexo laser',
      'informacion',
      'espacio-prueba',
    ]) {
      final resultados = await buscar(termino, categorias: ['laboratorio']);
      expect(resultados.single.id, 'espacio-prueba', reason: termino);
      expect(resultados.single.edificioId, 'edificio:PRUEBA');
    }
    expect(await buscar('laser', pisoId: 'otro'), isEmpty);
    expect(await buscar('', desplazamiento: 1), isEmpty);
    final cubiculo = (await buscar('c-01', categorias: ['cubiculo'])).single;
    expect(cubiculo.espacioPadreId, 'espacio-prueba');
    final detalle = detalleEspacioProvider(cubiculo.espacioPadreId!);
    final suscripcion = container.listen(detalle, (_, _) {});
    addTearDown(suscripcion.close);
    expect(
      (await container.read(detalle.future))?.edificioId,
      cubiculo.edificioId,
    );
  });

  testWidgets('rollback ante fallo SQLite, commit y reapertura sin downgrade', (
    _,
  ) async {
    var base = await OfflineDatabase.abrir(ruta);
    addTearDown(() async {
      if (base.isOpen) await base.close();
    });
    final catalogo = CatalogoLocal(
      () async => base,
      () async => snapshotPrueba(1),
    );
    await catalogo.preparar();
    await base.execute('''
      CREATE TRIGGER abortar_catalogo BEFORE INSERT ON catalogo_espacios
      BEGIN
        SELECT RAISE(ABORT, 'fallo de escritura de prueba');
      END
    ''');
    final inicial = await catalogo.preparar();
    await expectLater(
      catalogo.instalar(snapshotPrueba(2)),
      throwsA(isA<DatabaseException>()),
    );
    expect((await base.query('catalogo_estado')).single['version'], 1);
    expect(await catalogo.preparar(), inicial);
    expect(await catalogo.obtenerEspacio('espacio-prueba'), isNotNull);
    await base.execute('DROP TRIGGER abortar_catalogo');

    final invalido = documentoCatalogo(2);
    invalido['edificios'][0]['id'] = 'otro-id';
    invalido['pisos'][0]['edificio_id'] = 'otro-id';
    await expectLater(
      catalogo.instalar(SnapshotCatalogo.decodificar(jsonEncode(invalido))),
      throwsFormatException,
    );

    final v2 = documentoCatalogo(2);
    v2['espacios'][0]['nombre'] = 'Nombre corregido';
    v2['cubiculos'].clear();
    v2['conteos']['cubiculos'] = 0;
    await catalogo.instalar(SnapshotCatalogo.decodificar(jsonEncode(v2)));
    await base.close();
    base = await OfflineDatabase.abrir(ruta);
    final reinicio = CatalogoLocal(
      () async => base,
      () async => fail('No debe leer v1'),
    );
    expect((await reinicio.preparar()).version, 2);
    expect((await reinicio.instalar(snapshotPrueba(1))).version, 2);
    expect(
      (await reinicio.obtenerEspacio('espacio-prueba'))?.nombre,
      'Nombre corregido',
    );
    expect(
      await reinicio.obtenerCubiculosPorEspacio('espacio-prueba'),
      isEmpty,
    );
  });
}
