import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' show Point;
// El punto de inyección de la vista nativa es parte del plugin federado.
// ignore: depend_on_referenced_packages
import 'package:mapbox_maps_flutter_platform_interface/mapbox_maps_flutter_platform_interface_internal.dart'
    hide Size;
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/controles_mapa.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/geografia_campus.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/mapa_mapbox.dart';

final class _PlataformaMapa extends MapboxMapsFlutterPlatform {
  PlatformMapCreatedCallback? crear;

  @override
  Widget buildView({
    required String styleUri,
    PlatformMapCreatedCallback? onMapCreated,
    ViewportState? viewport,
    ViewportTransition? viewportTransition,
    void Function(bool)? viewportTransitionCompletion,
    void Function(MapEvent)? onMapEvent,
    MapOptions? mapOptions,
    bool? textureView,
    // ignore: experimental_member_use
    required AndroidPlatformViewHostingMode androidHostingMode,
    Set<Factory<OneSequenceGestureRecognizer>>? gestureRecognizers,
    bool? isOpaque = true,
  }) {
    crear = onMapCreated;
    return const SizedBox.expand();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Ajustes<T> implements SettingsPlatformInterface<T> {
  @override
  Future<void> updateSettings(T settings) async {}

  @override
  Future<T> getSettings() => throw UnimplementedError();
}

class _Gestos extends _Ajustes<GesturesSettings>
    implements GesturesSettingsPlatformInterface {
  @override
  Stream<MapContentGestureContext> get panEvents => const Stream.empty();

  @override
  Stream<MapContentGestureContext> get zoomEvents => const Stream.empty();

  @override
  Stream<MapContentGestureContext> get rotateEvents => const Stream.empty();

  @override
  Stream<MapContentGestureContext> get pitchEvents => const Stream.empty();

  @override
  Stream<MapKeyboardGestureContext> get keyboardEvents => const Stream.empty();
}

class _Ubicacion extends _Ajustes<LocationComponentSettings>
    implements LocationSettingsPlatformInterface {}

class _Escala extends _Ajustes<ScaleBarSettings>
    implements ScaleBarSettingsPlatformInterface {}

class _Brujula extends _Ajustes<CompassSettings>
    implements CompassSettingsPlatformInterface {}

class _Atribucion extends _Ajustes<AttributionSettings>
    implements AttributionSettingsPlatformInterface {}

class _Logo extends _Ajustes<LogoSettings>
    implements LogoSettingsPlatformInterface {}

class _Estilo implements StylePlatformInterface {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ControladorMapa implements MapboxMapPlatformInterface {
  final aplicadas = <CameraOptions>[];
  final encuadres = <List<Point>>[];
  final respuestasEncuadre = <Completer<CameraOptions>>[];
  int cancelaciones = 0;

  @override
  final style = _Estilo();
  @override
  final gestures = _Gestos();
  @override
  final location = _Ubicacion();
  @override
  final logo = _Logo();
  @override
  final attribution = _Atribucion();
  @override
  final scaleBar = _Escala();
  @override
  final compass = _Brujula();
  @override
  Future<void> setBounds(CameraBoundsOptions options) async {}

  @override
  Future<void> cancelCameraAnimation() async {
    cancelaciones++;
  }

  @override
  Future<void> setCamera(CameraOptions cameraOptions) async {
    aplicadas.add(cameraOptions);
  }

  @override
  Future<CameraOptions> cameraForCoordinatesPadding(
    List<Point> coordinates,
    CameraOptions camera,
    MbxEdgeInsets? coordinatesPadding,
    double? maxZoom,
    ScreenCoordinate? offset,
  ) {
    encuadres.add(coordinates);
    final respuesta = Completer<CameraOptions>();
    respuestasEncuadre.add(respuesta);
    return respuesta.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AssetsMapa extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => throw UnimplementedError();

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      switch (key) {
        'assets/geo/campus_boundary.geojson' =>
          '''
{"features":[{"geometry":{"type":"Polygon","coordinates":[[
  [-98.69,19.97],[-98.68,19.97],[-98.68,19.99],[-98.69,19.97]
]]}}]}
''',
        'assets/geo/buildings.geojson' => '{"features":[]}',
        _ => throw ArgumentError.value(key),
      };
}

const _docencia = Edificio(
  id: 'doc',
  nombre: 'Docencia',
  codigo: 'DOC-1',
  coordenadas: {'lat': 19.9787, 'lng': -98.6862},
);
const _biblioteca = Edificio(
  id: 'bib',
  nombre: 'Biblioteca',
  codigo: 'BIB-01',
  coordenadas: {'lat': 19.9801, 'lng': -98.6838},
);
const _ruta = [LatLng(19.9787, -98.6862), LatLng(19.9801, -98.6838)];
const _nuevaRuta = [LatLng(19.979, -98.686), LatLng(19.981, -98.682)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late GeografiaCampus geografia;

  Widget mapa({
    Edificio? seleccionado,
    OrigenGps? gps,
    List<LatLng> ruta = const [],
    double margen = 0,
    double alto = 400,
  }) => MediaQuery(
    data: const MediaQueryData(disableAnimations: true),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Overlay.wrap(
        child: Center(
          child: SizedBox(
            width: 500,
            height: alto,
            child: MapaMapbox(
              estilo: 'mapbox://styles/mapbox/streets-v12',
              edificios: const [_docencia, _biblioteca],
              geografia: geografia,
              seleccionado: seleccionado,
              onSeleccionar: (_) {},
              centrarGps: gps,
              geometriaRuta: ruta,
              margenInferior: margen,
            ),
          ),
        ),
      ),
    ),
  );

  Future<_ControladorMapa> conectar(WidgetTester tester) async {
    geografia = await GeografiaCampus.cargar(_AssetsMapa());
    MapboxMapsFlutterPlatform? anterior;
    try {
      anterior = MapboxMapsFlutterPlatform.instance;
    } on AssertionError {
      // El ejecutor aislado no registra plugins nativos.
    }
    final plataforma = _PlataformaMapa();
    MapboxMapsFlutterPlatform.instance = plataforma;
    if (anterior != null) {
      addTearDown(() => MapboxMapsFlutterPlatform.instance = anterior!);
    }
    await tester.pumpWidget(mapa());
    final controlador = _ControladorMapa();
    plataforma.crear!(controlador);
    await tester.pump();
    return controlador;
  }

  testWidgets('centra el GPS y la selección con el tamaño del nuevo layout', (
    tester,
  ) async {
    final controlador = await conectar(tester);
    final gps = OrigenGps(_ruta.first, 5, DateTime.utc(2026));
    await tester.pumpWidget(mapa(gps: gps, margen: 180, alto: 300));
    expect(tester.takeException(), isNull);
    final camaraGps = controlador.aplicadas.single;
    expect(camaraGps.center!.coordinates.lat, gps.coordenadas.latitude);
    expect(camaraGps.padding!.bottom, 150);
    expect(camaraGps.zoom, 17);

    // El centro de campus queda obsoleto cuando cambia la selección.
    tester.widget<ControlesMapa>(find.byType(ControlesMapa)).centrar();
    await tester.pumpWidget(mapa(gps: gps, seleccionado: _docencia));
    await tester.pumpWidget(mapa(gps: gps, seleccionado: _biblioteca));
    expect(tester.takeException(), isNull);
    expect(controlador.aplicadas, hasLength(3));
    expect(
      controlador.aplicadas
          .skip(1)
          .map((camara) => camara.center!.coordinates.lat),
      [_docencia, _biblioteca].map((e) => geografia.puntoEdificio(e)!.latitude),
    );
  });

  testWidgets('solo aplica el encuadre de la geometría más reciente', (
    tester,
  ) async {
    final controlador = await conectar(tester);
    await tester.pumpWidget(mapa(ruta: _ruta));
    await tester.pumpWidget(mapa(ruta: _nuevaRuta));
    expect(controlador.encuadres, hasLength(2));
    expect(
      controlador.encuadres.last.map((p) => p.coordinates.lat),
      _nuevaRuta.map((p) => p.latitude),
    );
    controlador.respuestasEncuadre.last.complete(CameraOptions(zoom: 16));
    await tester.pump();
    controlador.respuestasEncuadre.first.complete(CameraOptions(zoom: 15));
    await tester.pump();
    expect(controlador.aplicadas.single.zoom, 16);
    expect(controlador.cancelaciones, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('descarta la orden en cola y el encuadre al desmontar', (
    tester,
  ) async {
    final controlador = await conectar(tester);
    await tester.pumpWidget(mapa(ruta: _ruta));
    tester.widget<ControlesMapa>(find.byType(ControlesMapa)).centrar();
    await tester.pumpWidget(const SizedBox());
    controlador.respuestasEncuadre.single.complete(CameraOptions(zoom: 16));
    await tester.pump();
    expect(controlador.encuadres, hasLength(1));
    expect(controlador.cancelaciones, 0);
    expect(controlador.aplicadas, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
