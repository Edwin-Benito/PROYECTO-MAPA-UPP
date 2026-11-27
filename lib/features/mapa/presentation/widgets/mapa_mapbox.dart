import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:potro_mapa/core/tema/tema.dart';

import '../../domain/entities/edificio.dart';
import 'constantes_campus.dart';
import 'controles_mapa.dart';
import 'geografia_campus.dart';

class MapaMapbox extends StatefulWidget {
  const MapaMapbox({
    super.key,
    required this.estilo,
    required this.edificios,
    required this.geografia,
    required this.seleccionado,
    required this.onSeleccionar,
    this.geometriaRuta = const [],
  });

  final String estilo;
  final List<Edificio> edificios;
  final GeografiaCampus geografia;
  final Edificio? seleccionado;
  final ValueChanged<Edificio> onSeleccionar;

  /// Geometría ya calculada por el proveedor de routing.
  final List<LatLng> geometriaRuta;

  @override
  State<MapaMapbox> createState() => _MapaMapboxState();
}

class _MapaMapboxState extends State<MapaMapbox> {
  static const _campus = 'upp-campus';
  static const _edificios = 'upp-edificios';
  static const _huellas = 'upp-poligonos-edificios';
  static const _pines = 'upp-pines';
  static const _ruta = 'upp-ruta';

  late var _viewportInicial = _viewport();
  MapboxMap? _mapa;
  bool _capasListas = false;
  String? _error;
  int _intento = 0;

  static List<double> _geo(LatLng punto) => [punto.longitude, punto.latitude];

  static Point _punto(LatLng punto) =>
      Point(coordinates: Position(punto.longitude, punto.latitude));

  static String _coleccion(Iterable<Map<String, Object>> elementos) =>
      jsonEncode({'type': 'FeatureCollection', 'features': elementos.toList()});

  static Map<String, Object> _feature(
    String tipo,
    Object coordenadas, [
    Map<String, Object> propiedades = const {},
  ]) => {
    'type': 'Feature',
    'geometry': {'type': tipo, 'coordinates': coordenadas},
    'properties': propiedades,
  };

  String _datosEdificios() => _coleccion([
    for (final edificio in widget.edificios)
      if (widget.geografia.puntoEdificio(edificio) case final punto?)
        _feature('Point', _geo(punto), {
          'id': edificio.id,
          'codigo': edificio.codigo,
          'seleccionado': edificio.id == widget.seleccionado?.id,
        }),
  ]);

  String _datosRuta() => _coleccion([
    if (widget.geometriaRuta.length >= 2)
      _feature('LineString', widget.geometriaRuta.map(_geo).toList()),
  ]);

  CameraViewportState _viewport() {
    final punto = widget.geografia.puntoEdificio(widget.seleccionado);
    return CameraViewportState(
      center: _punto(punto ?? kCentroCampus),
      zoom: punto == null ? kZoomCampus : 17,
    );
  }

  Future<void> _crearMapa(MapboxMap mapa) async {
    _mapa = mapa;
    try {
      await mapa.setBounds(
        CameraBoundsOptions(
          minZoom: kZoomMinimo,
          maxZoom: kZoomMaximo,
          bounds: CoordinateBounds(
            southwest: _punto(widget.geografia.limitesCamara.first),
            northeast: _punto(widget.geografia.limitesCamara.last),
            infiniteBounds: false,
          ),
        ),
      );
    } on Exception {
      _mostrarError(mapa, 'No se pudo configurar la cámara.');
    }
  }

  void _mostrarError(MapboxMap mapa, String mensaje) {
    if (mounted && identical(mapa, _mapa)) setState(() => _error = mensaje);
  }

  Future<void> _cargarCapas() async {
    final mapa = _mapa;
    if (mapa == null || _capasListas) return;

    try {
      await mapa.addSource(
        GeoJsonSource(id: _campus, data: widget.geografia.perimetroGeoJson),
      );
      await mapa.addLayer(
        FillLayer(
          id: 'upp-campus-relleno',
          sourceId: _campus,
          fillColor: moradoUpp.toARGB32(),
          fillOpacity: 0.1,
        ),
      );
      await mapa.addLayer(
        LineLayer(
          id: 'upp-campus-contorno',
          sourceId: _campus,
          lineColor: moradoUpp.toARGB32(),
          lineWidth: 3,
        ),
      );
      await mapa.addLayer(
        SymbolLayer(
          id: 'upp-campus-etiqueta',
          sourceId: _campus,
          textField: 'Campus UPP',
          textSize: 12,
          textColor: moradoUpp.toARGB32(),
          textHaloColor: fondo.toARGB32(),
          textHaloWidth: 1.5,
        ),
      );

      await mapa.addSource(
        GeoJsonSource(id: _huellas, data: widget.geografia.edificiosGeoJson),
      );
      await mapa.addLayer(
        FillLayer(
          id: 'upp-edificios-relleno',
          sourceId: _huellas,
          fillColor: moradoUpp.toARGB32(),
          fillOpacity: 0.12,
        ),
      );

      await mapa.addSource(GeoJsonSource(id: _ruta, data: _datosRuta()));
      await mapa.addLayer(
        LineLayer(
          id: 'upp-ruta-linea',
          sourceId: _ruta,
          lineColor: moradoUpp.toARGB32(),
          lineWidth: 5,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
        ),
      );
      await mapa.addSource(
        GeoJsonSource(id: _edificios, data: _datosEdificios()),
      );
      await mapa.addLayer(
        CircleLayer(
          id: _pines,
          sourceId: _edificios,
          circleRadiusExpression: [
            'case',
            ['get', 'seleccionado'],
            23,
            20,
          ],
          circleColorExpression: [
            'case',
            ['get', 'seleccionado'],
            '#AC7E3E',
            '#49176D',
          ],
          circleStrokeColor: fondo.toARGB32(),
          circleStrokeWidth: 2.5,
        ),
      );
      await mapa.addLayer(
        SymbolLayer(
          id: 'upp-pines-codigos',
          sourceId: _edificios,
          textFieldExpression: ['get', 'codigo'],
          textSize: 10,
          textColor: fondo.toARGB32(),
          textAllowOverlap: true,
          textIgnorePlacement: true,
        ),
      );
      if (!mounted || !identical(mapa, _mapa)) return;
      mapa.addInteraction(
        TapInteraction(FeaturesetDescriptor(layerId: _pines), (feature, _) {
          for (final edificio in widget.edificios) {
            if (edificio.id == feature.properties['id']) {
              widget.onSeleccionar(edificio);
              break;
            }
          }
        }),
        interactionID: 'upp-seleccionar-edificio',
      );
      _capasListas = true;
      await _actualizarCapas();
    } on Exception {
      _mostrarError(mapa, 'No se pudieron cargar las capas del campus.');
    }
  }

  Future<void> _actualizarCapas() async {
    final mapa = _mapa;
    if (mapa == null || !_capasListas) return;
    try {
      await mapa.setStyleSourceProperty(_edificios, 'data', _datosEdificios());
      if (mounted && identical(mapa, _mapa)) {
        await mapa.setStyleSourceProperty(_ruta, 'data', _datosRuta());
      }
    } on Exception {
      _mostrarError(mapa, 'No se pudieron actualizar las capas del campus.');
    }
  }

  @override
  void didUpdateWidget(MapaMapbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final cambioSeleccion =
        oldWidget.seleccionado?.id != widget.seleccionado?.id;
    if (cambioSeleccion ||
        oldWidget.edificios != widget.edificios ||
        oldWidget.geometriaRuta != widget.geometriaRuta) {
      _actualizarCapas();
    }
    if (cambioSeleccion && _mapa == null) _viewportInicial = _viewport();
    if (widget.geografia.puntoEdificio(widget.seleccionado) case final punto?
        when cambioSeleccion) {
      _mover(centro: punto, zoom: 17);
    }
  }

  Future<void> _mover({
    LatLng? centro,
    double? zoom,
    double incremento = 0,
  }) async {
    final mapa = _mapa;
    if (mapa == null) return;
    try {
      final destino = zoom ?? (await mapa.getCameraState()).zoom + incremento;
      if (!mounted || !identical(mapa, _mapa)) return;
      await mapa.flyTo(
        CameraOptions(
          center: centro == null ? null : _punto(centro),
          zoom: destino.clamp(kZoomMinimo, kZoomMaximo).toDouble(),
        ),
        MapAnimationOptions(duration: 300),
      );
    } on Exception {
      _mostrarError(mapa, 'No se pudo mover la cámara.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        MapWidget(
          key: ValueKey(_intento),
          styleUri: widget.estilo,
          viewport: _viewportInicial,
          onMapCreated: _crearMapa,
          onStyleLoadedListener: (_) => _cargarCapas(),
          onMapLoadErrorListener: (evento) {
            if (evento.type == MapLoadErrorType.STYLE &&
                !_capasListas &&
                mounted) {
              setState(
                () => _error = 'No se pudo cargar el mapa. Revisa la conexión y el token público.',
              );
            }
          },
        ),
        ControlesMapa(
          acercar: () => _mover(incremento: 1),
          alejar: () => _mover(incremento: -1),
          centrar: () => _mover(centro: kCentroCampus, zoom: kZoomCampus),
        ),
        if (_error case final mensaje?)
          Align(
            alignment: Alignment.center,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(mensaje),
                    TextButton(
                      onPressed: () => setState(() {
                        _mapa = null;
                        _capasListas = false;
                        _error = null;
                        _viewportInicial = _viewport();
                        _intento++;
                      }),
                      child: const Text('Reintentar'),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
