import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:potro_mapa/features/busqueda/presentation/screens/busqueda_screen.dart';
import 'package:potro_mapa/features/catalogo/presentation/catalogo_providers.dart';
import 'package:potro_mapa/core/router/app_router.dart';
import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/presentation/viewmodels/busqueda_viewmodel.dart';
import 'package:potro_mapa/features/busqueda/presentation/widgets/resultado_list_tile.dart';
import 'package:potro_mapa/features/mapa/data/routing/accesos_ruta.dart';
import 'package:potro_mapa/features/mapa/data/routing/gestion_grafo_android.dart';
import 'package:potro_mapa/features/mapa/data/routing/routing_providers.dart';
import 'package:potro_mapa/features/mapa/data/routing/valhalla_local_routing_service.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/presentation/screens/espacio_detalle_screen.dart';
import 'package:potro_mapa/features/espacio/presentation/viewmodels/espacio_viewmodel.dart';
import 'package:potro_mapa/features/mapa/data/ubicacion/ubicacion_movil.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';
import 'package:potro_mapa/features/busqueda/domain/usecases/buscar_global.dart';
import 'package:potro_mapa/features/busqueda/domain/repositories/busqueda_repository.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/tipo_espacio.dart';
import 'package:potro_mapa/features/mapa/presentation/screens/mapa_screen.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/controles_mapa.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/mapa_mapbox.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/capa_selector.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/preparar_destino.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/ruta_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/tarjeta_edificios.dart';

const _docencia = Edificio(id: 'doc', codigo: 'DOC-2', nombre: 'Docencia 2');
const _biblioteca = Edificio(id: 'bib', codigo: 'BIB-01', nombre: 'Biblioteca');
const _canal = MethodChannel('potro_mapa/ubicacion');
const _resultadoEdificio = ResultadoBusqueda(
  id: 'doc',
  edificioId: 'doc',
  nombre: 'Docencia 2',
  tipo: 'DOC-2',
  edificio: '',
  categoria: 'edificio',
);
const _aula = ResultadoBusqueda(
  id: 'aula',
  edificioId: 'doc',
  nombre: 'Aula de pruebas',
  tipo: 'Aula',
  edificio: 'Docencia 2',
  pisoNombre: 'Sótano',
  categoria: 'aula',
);

class _BusquedaCampus implements BusquedaRepository {
  const _BusquedaCampus({this.sugerencias = false});

  final bool sugerencias;
  @override
  Future<List<ResultadoBusqueda>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int desplazamiento = 0,
    int limite = 50,
  }) async =>
      (termino == 'aula' || sugerencias && termino.isEmpty) &&
          (categorias == null ||
              categorias.isEmpty ||
              categorias.contains('aula'))
      ? [_aula]
      : [];

  @override
  Future<List<TipoEspacio>> obtenerTiposEspacio() async => [];
}

const _detalleAula = EspacioDetalle(
  id: 'aula',
  nombre: 'Aula de pruebas',
  edificioId: 'doc',
  edificio: 'Docencia 2',
  tipo: 'Aula',
  categoria: 'aula',
  piso: -1,
  estado: 'activo',
  accesos: 'Referencia del catálogo',
);

const _rutaPrueba = ResultadoRuta(
  geometria: [LatLng(19.9787, -98.6862), LatLng(19.9801, -98.6838)],
  distanciaMetros: 414.0,
  duracion: Duration(minutes: 5),
  instrucciones: [
    (
      texto: 'Continúa al norte.',
      tipo: null,
      distanciaMetros: 414.0,
      duracion: Duration(minutes: 5),
    ),
    (
      texto: 'Has llegado.',
      tipo: null,
      distanciaMetros: 0.0,
      duracion: Duration.zero,
    ),
  ],
);

class _RutaPresentacion extends RutaViewModel {
  @override
  EstadoRuta build() => const EstadoRuta(
    activo: true,
    origenCatalogo: DestinoCatalogo(edificioId: 'doc', nombre: 'Docencia 2'),
    destino: DestinoCatalogo(edificioId: 'bib', nombre: 'Biblioteca'),
    ruta: AsyncData(_rutaPrueba),
  );
}

class _CatalogoGuardado extends EstadoCatalogoNotifier {
  @override
  EstadoCatalogo build() => (
    fase: FaseCatalogo.disponible,
    local: (version: 1, actualizadoEn: DateTime.utc(2026, 12, 1)),
    falloActualizacion: true,
    revision: 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('buscar conserva resultados locales si falla la actualización', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          estadoCatalogoProvider.overrideWith(_CatalogoGuardado.new),
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_biblioteca]),
          ),
          busquedaRepositoryProvider.overrideWithValue(
            const _BusquedaCampus(sugerencias: true),
          ),
        ],
        child: const MaterialApp(home: BusquedaScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mostrando el catálogo guardado'), findsOneWidget);
    expect(find.byKey(const ValueKey('edificio:bib')), findsOneWidget);
    expect(find.text('Aula de pruebas'), findsOneWidget);
  });

  testWidgets('el panel distingue preparación, fallo local y disponibilidad', (
    tester,
  ) async {
    final primera = Completer<Map<String, String>>();
    final calculo = Completer<String>();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var intentos = 0;
    messenger.setMockMethodCallHandler(canalRutasOffline, (call) async {
      if (call.method == 'route') return calculo.future;
      expect(call.method, 'initialize');
      if (++intentos == 1) return primera.future;
      return {'sha256': 'a' * 64, 'bbox': '-99,19,-98,20'};
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(canalRutasOffline, null),
    );
    final contenedor = ProviderContainer.test(
      overrides: [
        motorRutaProvider.overrideWithValue(MotorRuta.offline),
        configuracionRutaProvider.overrideWithValue(null),
        routingServiceProvider.overrideWithValue(
          ValhallaLocalRoutingService(esAndroid: true),
        ),
        edificiosCampusProvider.overrideWithValue(
          const AsyncData([_docencia, _biblioteca]),
        ),
        accesosRutaProvider.overrideWith(
          (_) => const {
            'DOC-2': (id: 'doc', coordenadas: LatLng(19.9787, -98.6862)),
            'BIB-01': (id: 'bib', coordenadas: LatLng(19.9801, -98.6838)),
          },
        ),
      ],
    );
    contenedor.read(rutaViewModelProvider.notifier)
      ..abrir(const DestinoCatalogo(edificioId: 'bib', nombre: 'Biblioteca'))
      ..elegirOrigen(
        const DestinoCatalogo(edificioId: 'doc', nombre: 'Docencia 2'),
      );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: contenedor,
        child: const MaterialApp(home: Scaffold(body: PanelRuta())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calcular ruta').hitTestable());
    await tester.pump();
    expect(find.text('Preparando motor offline'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    primera.completeError(PlatformException(code: 'graph_missing'));
    await tester.pumpAndSettle();
    expect(find.text('Faltan archivos del grafo offline.'), findsOneWidget);
    expect(find.text('No hay conexión con el motor de rutas.'), findsNothing);
    expect(find.text('Biblioteca'), findsOneWidget);
    expect(find.text('Docencia 2'), findsOneWidget);

    await tester.tap(find.text('Volver a calcular').hitTestable());
    await tester.pump();
    expect(find.text('Motor offline disponible.'), findsOneWidget);
    expect(find.text('Calculando ruta'), findsOneWidget);
    calculo.completeError(PlatformException(code: 'out_of_coverage'));
    await tester.pumpAndSettle();
    expect(find.textContaining('fuera del extracto peatonal'), findsOneWidget);
    expect(find.text('Motor offline disponible.'), findsOneWidget);
  });

  for (final caso in [
    (nombre: 'pantalla estrecha', tamano: const Size(280, 600), escala: 1.0),
    (nombre: 'texto al 200 %', tamano: const Size(320, 640), escala: 2.0),
    (nombre: 'horizontal compacta', tamano: const Size(560, 320), escala: 2.0),
  ]) {
    testWidgets('el carrusel permite seleccionar en ${caso.nombre}', (
      tester,
    ) async {
      tester.view.physicalSize = caso.tamano;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const edificio = Edificio(
        id: 'largo',
        codigo: 'DOC-EXT-01',
        nombre: 'Edificio de Docencia e Investigación en Ciencias Aplicadas',
      );
      String? seleccionado;
      var ubicaciones = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('Mapa UPP')),
            body: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(caso.escala)),
                child: LayoutBuilder(
                  builder: (context, caja) => Column(
                    children: [
                      Expanded(
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ControlesMapa(
                              ubicar: () => ubicaciones++,
                              acercar: () {},
                              alejar: () {},
                              centrar: () {},
                            ),
                          ],
                        ),
                      ),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: caja.maxHeight * .44,
                        ),
                        child: StatefulBuilder(
                          builder: (context, setState) => TarjetaEdificios(
                            edificios: const [edificio, _biblioteca],
                            seleccionadoId: seleccionado,
                            onSeleccionar: (e) =>
                                setState(() => seleccionado = e.id),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byTooltip('${edificio.nombre} · ${edificio.codigo}\nVer plantas'),
        findsOneWidget,
      );

      await tester.tap(find.text(edificio.nombre));
      await tester.pump();
      expect(seleccionado, edificio.id);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byTooltip('Mi ubicación actual'));
      expect(ubicaciones, 1);

      final lista = find.descendant(
        of: find.byType(TarjetaEdificios),
        matching: find.byType(ListView),
      );
      await tester.drag(lista, const Offset(-440, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_biblioteca.nombre));
      expect(seleccionado, _biblioteca.id);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('el carrusel revela el edificio seleccionado desde el mapa', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const tercero = Edificio(
      id: 'tres',
      nombre: 'Edificio lejano',
      codigo: 'TER',
    );
    Future<void> mostrar(String id) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme,
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: SizedBox(
                width: 320,
                child: TarjetaEdificios(
                  edificios: const [_docencia, _biblioteca, tercero],
                  seleccionadoId: id,
                  onSeleccionar: (_) {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await mostrar(_docencia.id);
    final lista = find.descendant(
      of: find.byType(TarjetaEdificios),
      matching: find.byType(Scrollable),
    );
    expect(tester.state<ScrollableState>(lista).position.pixels, 0);
    await mostrar(tercero.id);
    expect(
      tester.state<ScrollableState>(lista).position.pixels,
      greaterThan(0),
    );
    expect(find.text(tercero.nombre).hitTestable(), findsOneWidget);
  });

  test('las plantas quedan aisladas al cambiar rápido de edificio', () async {
    final consultas = <String, Completer<List<Piso>>>{};
    final container = ProviderContainer(
      overrides: [
        pisosEdificioProvider.overrideWith(
          (ref, id) => (consultas[id] = Completer<List<Piso>>()).future,
        ),
      ],
    );
    addTearDown(container.dispose);
    final doc = pisosEdificioProvider('doc');
    final bib = pisosEdificioProvider('bib');
    container.listen(doc, (_, _) {});
    final seleccion = container.read(edificioSeleccionadoProvider.notifier);
    seleccion.seleccionar('doc');
    seleccion.seleccionar('bib');
    container.listen(bib, (_, _) {});
    expect(container.read(bib).isLoading, isTrue);
    consultas['bib']!.complete([
      const Piso(
        id: 'alta',
        edificioId: 'bib',
        numero: 2,
        nombre: 'Planta Alta',
      ),
    ]);
    await container.read(bib.future);
    consultas['doc']!.complete([
      const Piso(id: 'sotano', edificioId: 'doc', numero: -1, nombre: 'Sótano'),
    ]);
    await container.read(doc.future);
    expect(container.read(edificioSeleccionadoProvider), 'bib');
    expect(container.read(bib).value!.single.nombre, 'Planta Alta');
  });

  testWidgets(
    'un edificio de búsqueda abre sus plantas y carga espacios al expandir',
    (tester) async {
      tester.view.physicalSize = const Size(460, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var consultasPisos = <String>[];
      var consultasEspacios = <String?>[];
      final router = AppRouter.crear(ubicacionInicial: '/busqueda');
      addTearDown(router.dispose);
      final container = ProviderContainer(
        overrides: [
          estadoCatalogoProvider.overrideWith(_CatalogoGuardado.new),
          busquedaRepositoryProvider.overrideWithValue(const _BusquedaCampus()),
          detalleEspacioProvider.overrideWith((_, _) async => _detalleAula),
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_docencia, _biblioteca]),
          ),
          pisosEdificioProvider.overrideWith((ref, id) async {
            consultasPisos.add(id);
            return [
              Piso(id: 'sotano', edificioId: id, numero: -1, nombre: 'Sótano'),
            ];
          }),
          espaciosCatalogoProvider.overrideWith((ref, criterios) async {
            consultasEspacios.add(criterios.pisoId);
            return [_aula];
          }),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Docencia 2'));
      await tester.pumpAndSettle();
      expect(find.byType(CapaSelector), findsOneWidget);
      expect(find.byType(MapaScreen, skipOffstage: false), findsNothing);
      expect(consultasPisos, ['doc']);
      expect(consultasEspacios, isEmpty);
      await tester.tap(find.text('Sótano'));
      await tester.pumpAndSettle();
      expect(consultasEspacios, ['sotano']);
      await tester.ensureVisible(find.text('Aula de pruebas'));
      await tester.tap(find.text('Aula de pruebas'));
      await tester.pumpAndSettle();
      expect(find.byType(EspacioDetalleScreen), findsOneWidget);
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(CapaSelector), findsOneWidget);
      expect(find.text('Aula de pruebas'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar edificio'));
      await tester.pumpAndSettle();
      expect(find.byType(BusquedaScreen), findsOneWidget);
      expect(consultasPisos, ['doc']);
      expect(consultasEspacios, ['sotano']);
    },
  );

  testWidgets('Cerrar y Atrás conservan la lista de edificios de Buscar', (
    tester,
  ) async {
    final edificios = List.generate(
      22,
      (i) => Edificio(id: 'e-$i', codigo: 'E-$i', nombre: 'Edificio $i'),
    );
    final container = ProviderContainer.test(
      overrides: [
        estadoCatalogoProvider.overrideWith(_CatalogoGuardado.new),
        edificiosCampusProvider.overrideWithValue(AsyncData(edificios)),
        busquedaRepositoryProvider.overrideWithValue(const _BusquedaCampus()),
        pisosEdificioProvider.overrideWith((_, _) async => const []),
      ],
    );
    final router = AppRouter.crear(ubicacionInicial: '/busqueda');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final filtro = find.widgetWithText(FilterChip, 'Edificio');
    await tester.ensureVisible(filtro);
    await tester.tap(filtro);
    await tester.enterText(find.byType(TextField), 'Edificio');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    final lista = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    );
    final fila = find.byKey(const ValueKey('edificio:e-16'));
    await tester.scrollUntilVisible(fila, 250, scrollable: lista);
    await tester.pumpAndSettle();
    final posicion = tester.state<ScrollableState>(lista).position;
    final desplazamiento = posicion.pixels;
    expect(desplazamiento, greaterThan(0));

    for (final usarAtras in [false, true]) {
      await tester.tap(fila.hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(CapaSelector), findsOneWidget);
      if (usarAtras) {
        expect(await tester.binding.handlePopRoute(), isTrue);
      } else {
        await tester.tap(find.byTooltip('Cerrar edificio'));
      }
      await tester.pumpAndSettle();
      expect(find.byType(BusquedaScreen).hitTestable(), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'Edificio',
      );
      expect(tester.widget<FilterChip>(filtro).selected, isTrue);
      expect(tester.state<ScrollableState>(lista).position, same(posicion));
      expect(posicion.pixels, desplazamiento);
      expect(fila.hitTestable(), findsOneWidget);
      expect(router.canPop(), isFalse);
    }
  });

  testWidgets('la ficha de espacio regresa a Buscar; Cómo llegar abre Mapa', (
    tester,
  ) async {
    final container = ProviderContainer.test(
      overrides: [
        estadoCatalogoProvider.overrideWith(_CatalogoGuardado.new),
        edificiosCampusProvider.overrideWithValue(const AsyncData([_docencia])),
        busquedaRepositoryProvider.overrideWithValue(const _BusquedaCampus()),
        detalleEspacioProvider.overrideWith((_, _) async => _detalleAula),
        accesosRutaProvider.overrideWith((_) => const {}),
      ],
    );
    final router = AppRouter.crear(ubicacionInicial: '/busqueda');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final filtro = find.widgetWithText(FilterChip, 'Aula');
    await tester.tap(filtro);
    await tester.enterText(find.byType(TextField), 'aula');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    final fila = find.byKey(const ValueKey('aula:aula'));
    final resultados = container.read(busquedaViewModelProvider).requireValue;

    for (final usarAtras in [false, true]) {
      await tester.tap(fila.hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(EspacioDetalleScreen), findsOneWidget);
      if (usarAtras) {
        expect(await tester.binding.handlePopRoute(), isTrue);
      } else {
        await tester.tap(find.byType(BackButton));
      }
      await tester.pumpAndSettle();
      expect(find.byType(BusquedaScreen).hitTestable(), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        'aula',
      );
      expect(tester.widget<FilterChip>(filtro).selected, isTrue);
      expect(fila.hitTestable(), findsOneWidget);
      expect(
        container.read(busquedaViewModelProvider).requireValue,
        same(resultados),
      );
    }

    await tester.tap(fila.hitTestable());
    await tester.pumpAndSettle();
    final comoLlegar = find.descendant(
      of: find.byType(EspacioDetalleScreen),
      matching: find.text('Cómo llegar'),
    );
    await tester.scrollUntilVisible(comoLlegar, 90);
    await tester.ensureVisible(comoLlegar);
    await tester.pumpAndSettle();
    await tester.tap(comoLlegar.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(EspacioDetalleScreen), findsNothing);
    expect(find.byType(MapaScreen).hitTestable(), findsOneWidget);
    expect(find.byType(PanelRuta), findsOneWidget);
    final estado = container.read(rutaViewModelProvider);
    expect(estado.destino?.espacioId, 'aula');
    expect(estado.destino?.edificioId, 'doc');
    expect(estado.destino?.nivel, -1);
    await container.read(rutaViewModelProvider.notifier).calcular();
    expect(container.read(rutaViewModelProvider).ruta.value, isNull);
  });

  testWidgets('Cerrar y Atrás devuelven la ficha al mismo Mapa', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(460, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer.test(
      overrides: [
        edificiosCampusProvider.overrideWithValue(const AsyncData([_docencia])),
        pisosEdificioProvider.overrideWith(
          (_, id) async => [
            Piso(id: 'sotano', edificioId: id, numero: -1, nombre: 'Sótano'),
          ],
        ),
        espaciosCatalogoProvider.overrideWith((_, _) async => [_aula]),
        detalleEspacioProvider.overrideWith((_, _) async => _detalleAula),
      ],
    );
    final router = AppRouter.crear();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    final mapa = find.byType(MapaScreen);
    final elemento = tester.element(mapa);
    for (final usarAtras in [false, true]) {
      await tester.tap(find.text('Docencia 2').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(CapaSelector), findsOneWidget);
      if (usarAtras) {
        expect(await tester.binding.handlePopRoute(), isTrue);
      } else {
        await tester.tap(find.byTooltip('Cerrar edificio'));
      }
      await tester.pumpAndSettle();
      expect(find.byType(CapaSelector), findsNothing);
      expect(tester.element(mapa.hitTestable()), same(elemento));
      expect(router.canPop(), isFalse);
    }
    await tester.tap(find.text('Docencia 2').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sótano').hitTestable());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Aula de pruebas'));
    await tester.tap(find.text('Aula de pruebas').hitTestable());
    await tester.pumpAndSettle();
    expect(find.byType(EspacioDetalleScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(CapaSelector), findsOneWidget);
    expect(find.text('Aula de pruebas'), findsOneWidget);
    await tester.tap(find.byTooltip('Cerrar edificio'));
    await tester.pumpAndSettle();
    expect(tester.element(mapa.hitTestable()), same(elemento));
    expect(router.canPop(), isFalse);
  });

  testWidgets('Cómo llegar cierra el panel del edificio y mantiene el mapa', (
    tester,
  ) async {
    final container = ProviderContainer.test(
      overrides: [
        edificiosCampusProvider.overrideWithValue(const AsyncData([_docencia])),
        pisosEdificioProvider.overrideWith((_, _) async => const []),
        accesosRutaProvider.overrideWith((_) => const {}),
      ],
    );
    final router = AppRouter.crear(ubicacionInicial: '/mapa?edificio=doc');
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    await tester.tap(
      find
          .descendant(
            of: find.byType(DraggableScrollableSheet),
            matching: find.text('Cómo llegar'),
          )
          .hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CapaSelector), findsNothing);
    expect(find.byType(MapaScreen), findsOneWidget);
    expect(find.byType(PanelRuta), findsOneWidget);
    expect(container.read(rutaViewModelProvider).destino?.edificioId, 'doc');
  });

  for (final tamano in [const Size(280, 520), const Size(560, 320)]) {
    testWidgets(
      'abre navegación desde búsqueda y elige destino al 200 % en $tamano',
      (tester) async {
        tester.view.physicalSize = tamano;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final contenedor = ProviderContainer.test(
          overrides: [
            edificiosCampusProvider.overrideWithValue(
              const AsyncData([_docencia, _biblioteca]),
            ),
            busquedaRepositoryProvider.overrideWithValue(
              const _BusquedaCampus(),
            ),
            accesosRutaProvider.overrideWith((_) => const {}),
          ],
        );
        final router = GoRouter(
          initialLocation: '/busqueda',
          routes: [
            GoRoute(
              path: '/busqueda',
              builder: (_, _) => const Scaffold(
                body: ResultadoListTile(resultado: _resultadoEdificio),
              ),
            ),
            GoRoute(path: '/mapa', builder: (_, _) => const MapaScreen()),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: contenedor,
            child: MaterialApp.router(
              routerConfig: router,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: child!,
              ),
            ),
          ),
        );
        await tester.tap(find.byTooltip('Cómo llegar a Docencia 2'));
        await tester.pumpAndSettle();
        expect(router.routeInformationProvider.value.uri.path, '/mapa');
        expect(
          contenedor.read(rutaViewModelProvider).destino?.edificioId,
          'doc',
        );
        final panel = find.byType(PanelRuta);
        final vista = find.descendant(
          of: panel,
          matching: find.byType(CustomScrollView),
        );

        Future<void> tocarEnPanel(String etiqueta) async {
          final fila = find.descendant(
            of: panel,
            matching: find.widgetWithText(ListTile, etiqueta),
          );
          final objetivo = find
              .descendant(of: fila, matching: find.text(etiqueta))
              .hitTestable();
          // Una opción puede estar construida fuera de la región visible.
          for (var i = 0; i < 12 && objetivo.evaluate().isEmpty; i++) {
            await tester.drag(vista, const Offset(0, -55));
            await tester.pumpAndSettle();
          }
          expect(
            objetivo,
            findsOneWidget,
            reason: 'Opción accesible: $etiqueta',
          );
          await tester.tap(objetivo);
          await tester.pumpAndSettle();
        }

        await tocarEnPanel('Destino');
        expect(find.text('Buscar destino'), findsOneWidget);
        await tocarEnPanel('Biblioteca');
        expect(
          contenedor.read(rutaViewModelProvider).destino?.edificioId,
          'bib',
        );
        await tocarEnPanel('Origen');
        expect(find.text('Buscar origen'), findsOneWidget);
        await tocarEnPanel('Docencia 2');
        expect(
          contenedor.read(rutaViewModelProvider).origenCatalogo?.edificioId,
          'doc',
        );
        expect(find.byType(MapaScreen), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'busca un aula como origen y conserva edificio y planta al intercambiar',
    (tester) async {
      final contenedor = ProviderContainer.test(
        overrides: [
          buscarGlobalProvider.overrideWithValue(
            BuscarGlobal(const _BusquedaCampus()),
          ),
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_docencia, _biblioteca]),
          ),
          accesosRutaProvider.overrideWith((_) => const {}),
        ],
      );
      final modelo = contenedor.read(rutaViewModelProvider.notifier);
      modelo.abrir(
        const DestinoCatalogo(edificioId: 'bib', nombre: 'Biblioteca'),
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: contenedor,
          child: const MaterialApp(home: Scaffold(body: PanelRuta())),
        ),
      );
      await tester.tap(find.text('Origen'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'aula');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.textContaining('Docencia 2 · Sótano'), findsOneWidget);
      await tester.tap(find.text('Aula de pruebas').hitTestable());
      await tester.pumpAndSettle();
      final origen = contenedor.read(rutaViewModelProvider).origenCatalogo!;
      expect(
        (origen.espacioId, origen.edificioId, origen.piso),
        ('aula', 'doc', 'Sótano'),
      );
      await tester.tap(find.text('Intercambiar').hitTestable());
      await tester.pumpAndSettle();
      expect(contenedor.read(rutaViewModelProvider).destino, same(origen));
    },
  );

  testWidgets(
    'una ruta minimizada conserva el recorrido y el paso del guiado',
    (tester) async {
      tester.view.physicalSize = const Size(390, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final contenedor = ProviderContainer.test(
        overrides: [
          rutaViewModelProvider.overrideWith(_RutaPresentacion.new),
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_docencia, _biblioteca]),
          ),
          accesosRutaProvider.overrideWith((_) => const {}),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: contenedor,
          child: MaterialApp(theme: appTheme, home: const MapaScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final panel = find.byType(PanelRuta);
      final superficieMapa = find.textContaining(
        'Configura un token público de Mapbox',
      );
      final mapa = tester.element(superficieMapa);
      final zonaMapa = tester.getRect(find.byType(MapaScreen));
      final hojaIntermedia = tester.getRect(panel);
      final estadoInicial = contenedor.read(rutaViewModelProvider);
      final geometria = estadoInicial.ruta.value!.geometria;
      await tester.tap(find.byTooltip('Minimizar ruta').hitTestable());
      await tester.pumpAndSettle();
      final hojaMinimizada = tester.getRect(panel);
      expect(
        hojaMinimizada.intersect(zonaMapa).top,
        greaterThan(hojaIntermedia.intersect(zonaMapa).top),
      );
      expect(find.text('Biblioteca').hitTestable(), findsOneWidget);
      expect(find.text('5 min').hitTestable(), findsOneWidget);
      expect(find.text('414 m').hitTestable(), findsOneWidget);
      final iniciarCompacto = find
          .widgetWithText(FilledButton, 'Iniciar guiado')
          .hitTestable();
      expect(iniciarCompacto, findsOneWidget);
      final boton = tester.getRect(iniciarCompacto);
      expect(hojaMinimizada.intersect(boton), boton);
      expect(superficieMapa.hitTestable(), findsOneWidget);
      expect(tester.element(superficieMapa), same(mapa));
      final estadoMinimizado = contenedor.read(rutaViewModelProvider);
      expect(estadoMinimizado.ruta.value!.geometria, same(geometria));
      expect(
        estadoMinimizado.origenCatalogo,
        same(estadoInicial.origenCatalogo),
      );
      expect(estadoMinimizado.destino, same(estadoInicial.destino));

      await tester.tap(find.byTooltip('Expandir ruta').hitTestable());
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, greaterThan(hojaIntermedia.height));
      await tester.tap(find.text('Iniciar guiado').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Continúa al norte.'), findsOneWidget);
      await tester.tap(find.byTooltip('Minimizar ruta').hitTestable());
      await tester.pumpAndSettle();
      expect(find.text('Continúa al norte.'), findsNothing);
      expect(find.text('Guiado activo').hitTestable(), findsOneWidget);
      expect(find.text('Paso 1 de 2').hitTestable(), findsOneWidget);
      expect(find.text('414 m restantes').hitTestable(), findsOneWidget);
      expect(find.text('Iniciar guiado'), findsNothing);
      expect(contenedor.read(rutaViewModelProvider).paso, 0);
      expect(
        contenedor.read(rutaViewModelProvider).ruta.value!.geometria,
        same(geometria),
      );

      await tester.tap(find.byTooltip('Expandir ruta').hitTestable());
      await tester.pumpAndSettle();
      final avanzar = find
          .widgetWithText(FilledButton, 'Confirmar paso')
          .hitTestable();
      expect(tester.getSize(avanzar).height, greaterThanOrEqualTo(48));
      await tester.tap(avanzar);
      await tester.pumpAndSettle();
      expect(find.text('Llegada'), findsOneWidget);
      expect(contenedor.read(rutaViewModelProvider).paso, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'el selector propone espacios publicados aunque no tengan acceso validado',
    (tester) async {
      final contenedor = ProviderContainer.test(
        overrides: [
          buscarGlobalProvider.overrideWithValue(
            BuscarGlobal(const _BusquedaCampus(sugerencias: true)),
          ),
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_docencia, _biblioteca]),
          ),
          accesosRutaProvider.overrideWith((_) => const {}),
        ],
      );
      contenedor.read(rutaViewModelProvider.notifier).abrir();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: contenedor,
          child: MaterialApp(
            theme: appTheme,
            home: const Scaffold(body: PanelRuta()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Destino').hitTestable());
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.text('Aula de pruebas').hitTestable());
      await tester.pumpAndSettle();
      expect(contenedor.read(rutaViewModelProvider).destino?.espacioId, 'aula');
      expect(find.textContaining('Acceso exterior pendiente'), findsOneWidget);
    },
  );

  testWidgets(
    'mantiene la búsqueda con teclado en horizontal y texto al 200 %',
    (tester) async {
      tester.view.physicalSize = const Size(560, 320);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      final contenedor = ProviderContainer.test(
        overrides: [
          buscarGlobalProvider.overrideWithValue(
            BuscarGlobal(const _BusquedaCampus()),
          ),
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_docencia, _biblioteca]),
          ),
          accesosRutaProvider.overrideWith((_) => const {}),
        ],
      );
      contenedor.read(rutaViewModelProvider.notifier).abrir();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: contenedor,
          child: MaterialApp(
            home: const MapaScreen(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final panel = find.byType(PanelRuta);
      final vista = find.descendant(
        of: panel,
        matching: find.byType(CustomScrollView),
      );
      final mapa = find.textContaining('Configura un token público de Mapbox');
      final superficieMapa = tester.element(mapa);

      Future<Finder> alcanzarEnPanel(Finder control) async {
        final visible = find
            .descendant(of: panel, matching: control)
            .hitTestable();
        for (var i = 0; i < 12 && visible.evaluate().isEmpty; i++) {
          final rect = tester.getRect(vista);
          // Arrastra el borde del viewport vertical, fuera de los filtros
          // horizontales y del campo de texto.
          await tester.dragFrom(
            Offset(rect.left + 8, rect.center.dy),
            const Offset(0, -60),
          );
          await tester.pumpAndSettle();
        }
        expect(visible, findsOneWidget);
        return visible;
      }

      expect(mapa.hitTestable(), findsOneWidget);
      final altoIntermedio = tester.getSize(panel).height;
      await tester.tap(find.byTooltip('Expandir ruta').hitTestable());
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).height, greaterThan(altoIntermedio));
      final destino = await alcanzarEnPanel(
        find.byKey(PanelRuta.campoDestinoKey),
      );
      await tester.tap(destino);
      await tester.pumpAndSettle();
      expect(find.text('Buscar destino'), findsOneWidget);
      final campo = find.byType(TextField);
      await tester.tap(await alcanzarEnPanel(campo));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);
      tester.view.viewInsets = const FakeViewPadding(bottom: 130);
      await tester.pumpAndSettle();
      expect(mapa.hitTestable(), findsOneWidget);

      await tester.enterText(campo, 'aula');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      final aula = await alcanzarEnPanel(find.text('Aula de pruebas'));
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(aula);
      await tester.pumpAndSettle();
      expect(contenedor.read(rutaViewModelProvider).destino?.espacioId, 'aula');
      expect(find.byType(MapaScreen), findsOneWidget);
      expect(mapa.hitTestable(), findsOneWidget);
      expect(tester.element(mapa), same(superficieMapa));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Cómo llegar desde la ficha conserva la identidad del espacio', (
    tester,
  ) async {
    final contenedor = ProviderContainer.test(
      overrides: [
        detalleEspacioProvider.overrideWith(
          (_, _) async => const EspacioDetalle(
            id: 'aula',
            nombre: 'Aula de pruebas',
            edificioId: 'doc',
            edificio: 'Docencia 2',
            tipo: 'Aula',
            categoria: 'aula',
            piso: -1,
            estado: 'activo',
            accesos: 'Referencia del catálogo',
          ),
        ),
      ],
    );
    final router = GoRouter(
      initialLocation: '/espacio',
      routes: [
        GoRoute(
          path: '/espacio',
          builder: (_, _) => const EspacioDetalleScreen(id: 'aula'),
        ),
        GoRoute(
          path: '/mapa',
          builder: (_, _) => const Scaffold(body: Text('Mapa')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: contenedor,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Cómo llegar'), 90);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cómo llegar').hitTestable());
    await tester.pumpAndSettle();
    final destino = contenedor.read(rutaViewModelProvider).destino!;
    expect(
      (destino.espacioId, destino.edificioId, destino.edificio, destino.nivel),
      ('aula', 'doc', 'Docencia 2', -1),
    );
    expect(destino.indicaciones, 'Referencia del catálogo');
    expect(find.text('Mapa'), findsOneWidget);
  });

  testWidgets(
    'el canal GPS se comparte y el marcador expira sin solicitudes nuevas',
    (tester) async {
      var llamadas = 0;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_canal, (_) async {
        llamadas++;
        return {
          'lat': 19.98,
          'lng': -98.68,
          'precision': 12.0,
          'fecha': DateTime.now()
              .subtract(const Duration(seconds: 29))
              .millisecondsSinceEpoch,
        };
      });
      addTearDown(() => messenger.setMockMethodCallHandler(_canal, null));
      final contenedor = ProviderContainer.test();
      final gps = contenedor.read(posicionActualProvider.notifier);
      final pendiente = Future.wait([gps.obtener(), gps.obtener()]);
      await tester.pump();
      await pendiente;
      expect(llamadas, 1);
      expect(
        contenedor.read(posicionActualProvider).value?.precisionMetros,
        12,
      );
      await tester.pump(const Duration(seconds: 2));
      expect(contenedor.read(posicionActualProvider).value, isNull);
      expect(
        contenedor.read(posicionActualProvider).error,
        isA<PlatformException>().having(
          (error) => error.code,
          'code',
          'antigua',
        ),
      );
    },
  );

  testWidgets(
    'recibe GPS en el mapa y suspende el flujo al perder visibilidad',
    (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      const eventos = EventChannel('potro_mapa/ubicacion/eventos');
      var lecturas = 0;
      var altas = 0;
      var bajas = 0;
      late MockStreamHandlerEventSink canal;
      final fecha = DateTime.now();
      Map<String, Object> fix(double lat, int metros, int segundos) => {
        'lat': lat,
        'lng': -98.68,
        'precision': metros,
        'fecha': fecha.add(Duration(seconds: segundos)).millisecondsSinceEpoch,
      };
      var permiso = false;
      messenger.setMockMethodCallHandler(_canal, (call) async {
        if (call.method == 'autorizada') return permiso;
        expectSync(call.method, 'obtenerActual');
        permiso = true;
        lecturas++;
        return fix(19.98, 12, 0);
      });
      messenger.setMockStreamHandler(
        eventos,
        MockStreamHandler.inline(
          onListen: (_, flujo) {
            altas++;
            canal = flujo;
          },
          onCancel: (_) => bajas++,
        ),
      );
      final container = ProviderContainer.test(
        overrides: [
          edificiosCampusProvider.overrideWithValue(const AsyncData([])),
        ],
      );
      final posicion = container.read(posicionActualProvider.notifier);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      Widget mapa({bool activo = true}) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: TickerMode(enabled: activo, child: const MapaScreen()),
        ),
      );
      await tester.pumpWidget(mapa());
      await tester.pumpAndSettle();
      expect(altas, 0);
      final obtener = posicion.obtener();
      await tester.pumpAndSettle();
      await obtener;
      expect(lecturas, 1);
      expect(altas, 1);
      canal.success(fix(19.981, 8, 1));
      await tester.pump();
      expect(
        container.read(posicionActualProvider).value?.coordenadas.latitude,
        19.981,
      );
      expect(container.read(posicionActualProvider).value?.precisionMetros, 8);
      canal.success(fix(19.982, 8, -45));
      await tester.pump();
      expect(
        container.read(posicionActualProvider).value?.coordenadas.latitude,
        19.981,
      );
      final contextoMapa = tester.element(find.byType(MapaScreen));
      unawaited(
        showModalBottomSheet<void>(
          context: contextoMapa,
          builder: (_) => const SizedBox(height: 120, child: Text('Capas')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Capas'), findsOneWidget);
      expect(bajas, 0);
      expect(container.read(posicionActualProvider).value?.precisionMetros, 8);
      Navigator.of(contextoMapa).pop();
      await tester.pumpAndSettle();
      expect(altas, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(bajas, 1);
      expect(container.read(posicionActualProvider).value, isNull);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(altas, 2);
      await tester.pumpWidget(mapa(activo: false));
      await tester.pump();
      expect(bajas, 2);
      await tester.pumpWidget(mapa());
      await tester.pump();
      expect(altas, 3);
      canal.error(code: 'denegado');
      await tester.pump();
      expect(bajas, 3);
      expect(
        container.read(posicionActualProvider).error,
        isA<PlatformException>(),
      );
      expect(lecturas, 1);
      permiso = true;
      await tester.pumpWidget(mapa(activo: false));
      await tester.pump();
      await tester.pumpWidget(mapa());
      await tester.pump();
      expect(altas, 4);
      expect(lecturas, 1);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('la altura compacta mide su contenido con movimiento reducido', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer.test(
      overrides: [
        rutaViewModelProvider.overrideWith(_RutaPresentacion.new),
        edificiosCampusProvider.overrideWithValue(
          const AsyncData([_docencia, _biblioteca]),
        ),
        accesosRutaProvider.overrideWith((_) => const {}),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: appTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const MapaScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final panel = find.byType(PanelRuta);
    final antes = tester.getSize(panel).height;
    await tester.tap(find.byTooltip('Minimizar ruta').hitTestable());
    await tester.pump();
    await tester.pump();
    await tester.pump();
    final rect = tester.getRect(panel);
    expect(rect.height, lessThan(antes));
    final inicio = find
        .widgetWithText(FilledButton, 'Iniciar guiado')
        .hitTestable();
    expect(inicio, findsOneWidget);
    final boton = tester.getRect(inicio);
    expect(rect.intersect(boton), boton);
    expect(rect.bottom - boton.bottom, lessThanOrEqualTo(16));
    expect(tester.binding.transientCallbackCount, 0);
  });

  test(
    'el encuadre reserva espacio para controles y evita un área insuficiente',
    () {
      final normal = espacioEncuadreRuta(
        const Size(400, 660),
        inferior: 140,
        lateral: 0,
      );
      expect(normal, isNotNull);
      expect(normal!.bottom, greaterThan(140));
      expect(normal.right, greaterThan(normal.left));
      expect(
        espacioEncuadreRuta(const Size(400, 660), inferior: 545, lateral: 0),
        isNull,
      );
      expect(
        espacioEncuadreRuta(const Size(560, 320), inferior: 0, lateral: 310),
        isNotNull,
      );
      expect(
        espacioEncuadreRuta(const Size(560, 150), inferior: 0, lateral: 310),
        isNull,
      );
    },
  );

  test(
    'la maniobra usa el tipo del motor y un símbolo neutral al desconocerlo',
    () {
      expect(iconoManiobra(10), Icons.turn_right);
      expect(iconoManiobra(15), Icons.turn_left);
      expect(iconoManiobra(4), Icons.flag_outlined);
      expect(iconoManiobra(999), Icons.directions_walk);
      expect(iconoManiobra(null), Icons.directions_walk);
    },
  );

  testWidgets('el origen edificio evita permisos y GPS muestra denegación', (
    tester,
  ) async {
    var solicitudes = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_canal, (call) async {
      solicitudes++;
      throw PlatformException(code: 'denegado');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_canal, null));
    final contenedor = ProviderContainer.test(
      overrides: [
        buscarGlobalProvider.overrideWithValue(
          BuscarGlobal(const _BusquedaCampus()),
        ),
        accesosRutaProvider.overrideWith((_) => const {}),
        edificiosCampusProvider.overrideWithValue(
          const AsyncData([_docencia, _biblioteca]),
        ),
      ],
    );
    contenedor
        .read(rutaViewModelProvider.notifier)
        .abrir(
          const DestinoCatalogo(
            edificioId: 'doc',
            nombre: 'Docencia 2',
            espacioId: null,
            piso: null,
            indicaciones: null,
          ),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: contenedor,
        child: const MaterialApp(home: Scaffold(body: PanelRuta())),
      ),
    );
    await tester.pumpAndSettle();
    expect(solicitudes, 0);
    await tester.tap(find.text('Origen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bibli');
    await tester.pumpAndSettle();
    final biblioteca = find.widgetWithText(ListTile, 'Biblioteca');
    await tester.ensureVisible(biblioteca);
    await tester.pumpAndSettle();
    await tester.tap(biblioteca.hitTestable());
    await tester.pumpAndSettle();
    expect(find.textContaining('Acceso exterior pendiente'), findsOneWidget);
    expect(solicitudes, 0);
    await tester.tap(find.text('Origen').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mi ubicación actual').hitTestable());
    await tester.pumpAndSettle();
    expect(solicitudes, 1);
    expect(find.textContaining('Permite el acceso'), findsOneWidget);
  });

  test(
    'rechaza posiciones antiguas, imprecisas y servicios desactivados',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      addTearDown(() => messenger.setMockMethodCallHandler(_canal, null));
      final ahora = DateTime.now().millisecondsSinceEpoch;
      Future<void> verificar(String error, int fecha, double precision) async {
        messenger.setMockMethodCallHandler(
          _canal,
          (_) async => {
            'lat': 19.98,
            'lng': -98.68,
            'fecha': fecha,
            'precision': precision,
          },
        );
        await expectLater(
          const UbicacionMovil().obtenerActual(),
          throwsA(
            isA<PlatformException>().having((e) => e.code, 'code', error),
          ),
        );
      }

      await verificar('antigua', ahora - 45 * 1000, 5);
      await verificar('imprecisa', ahora, 300);
      messenger.setMockMethodCallHandler(_canal, (_) async {
        throw PlatformException(code: 'desactivado');
      });
      await expectLater(
        const UbicacionMovil().obtenerActual(),
        throwsA(
          isA<PlatformException>().having((e) => e.code, 'code', 'desactivado'),
        ),
      );
    },
  );
}
