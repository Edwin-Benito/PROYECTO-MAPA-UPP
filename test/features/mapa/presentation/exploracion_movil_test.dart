import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/presentation/viewmodels/busqueda_viewmodel.dart';
import 'package:potro_mapa/features/busqueda/presentation/widgets/resultado_list_tile.dart';
import 'package:potro_mapa/features/mapa/data/ubicacion/ubicacion_movil.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/presentation/screens/mapa_screen.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/controles_mapa.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/preparar_destino.dart';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: ResultadoListTile(resultado: _resultadoEdificio),
            ),
          ),
          GoRoute(
            path: '/mapa',
            builder: (_, state) => MapaScreen(
              edificioSolicitado: state.uri.queryParameters['edificio'],
            ),
          ),
          GoRoute(
            path: '/espacio/:id',
            builder: (_, state) =>
                Scaffold(body: Text('Detalle ${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      final container = ProviderContainer(
        overrides: [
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
      await tester.tap(find.text('Docencia 2'));
      await tester.pumpAndSettle();
      expect(container.read(edificioSeleccionadoProvider), 'doc');
      expect(consultasPisos, ['doc']);
      expect(consultasEspacios, isEmpty);
      await tester.tap(find.text('Sótano'));
      await tester.pumpAndSettle();
      expect(consultasEspacios, ['sotano']);
      await tester.ensureVisible(find.text('Aula de pruebas'));
      await tester.tap(find.text('Aula de pruebas'));
      await tester.pumpAndSettle();
      expect(find.text('Detalle aula'), findsOneWidget);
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
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          edificiosCampusProvider.overrideWithValue(
            const AsyncData([_docencia, _biblioteca]),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => mostrarPreparacionRuta(context, (
                  edificioId: 'doc',
                  nombre: 'Docencia 2',
                  espacioId: null,
                  piso: null,
                  indicaciones: null,
                )),
                child: const Text('Destino'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Destino'));
    await tester.pumpAndSettle();
    expect(solicitudes, 0);
    await tester.tap(find.text('Elegir un edificio'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'bibli');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Biblioteca'));
    await tester.tap(find.text('Biblioteca'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Acceso exterior pendiente'), findsOneWidget);
    expect(solicitudes, 0);
    await tester.tap(find.text('Mi ubicación actual'));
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
