import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:latlong2/latlong.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:potro_mapa/core/tema/tema.dart';

import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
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
    this.posicion,
    this.onUbicar,
    this.margenInferior = 0,
  });

  final String estilo;
  final List<Edificio> edificios;
  final GeografiaCampus geografia;
  final Edificio? seleccionado;
  final ValueChanged<Edificio> onSeleccionar;

  /// Geometría ya calculada por el proveedor de routing.
  final List<LatLng> geometriaRuta;
  final OrigenGps? posicion;
  final VoidCallback? onUbicar;
  final double margenInferior;

  @override
  State<MapaMapbox> createState() => _MapaMapboxState();
}

class _MapaMapboxState extends State<MapaMapbox> {
  static const _campus = 'upp-campus';
  static const _edificios = 'upp-edificios';
  static const _huellas = 'upp-poligonos-edificios';
  static const _pines = 'upp-pines';
  static const _ruta = 'upp-ruta';
  static const _ubicacion = 'upp-ubicacion';
  static const _interaccionPines = 'upp-seleccionar-edificio';

  late String _estiloCargado = widget.estilo;
  String? _pinesEnMapa;
  String? _rutaEnMapa;
  String? _ubicacionEnMapa;
  bool _actualizando = false;
  bool _pendiente = false;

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

  String _datosUbicacion() => _coleccion([
    if (widget.posicion case final posicion?)
      _feature('Point', _geo(posicion.coordenadas)),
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

      final rutaInicial = _datosRuta();
      await mapa.addSource(GeoJsonSource(id: _ruta, data: rutaInicial));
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
      final pinesIniciales = _datosEdificios();
      await mapa.addSource(GeoJsonSource(id: _edificios, data: pinesIniciales));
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
      final ubicacionInicial = _datosUbicacion();
      await mapa.addSource(
        GeoJsonSource(id: _ubicacion, data: ubicacionInicial),
      );
      await mapa.addLayer(
        CircleLayer(
          id: 'upp-posicion',
          sourceId: _ubicacion,
          circleRadius: 8,
          circleColor: const Color(0xFF1764A0).toARGB32(),
          circleStrokeWidth: 3,
          circleStrokeColor: fondo.toARGB32(),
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
        interactionID: _interaccionPines,
      );
      _pinesEnMapa = pinesIniciales;
      _rutaEnMapa = rutaInicial;
      _ubicacionEnMapa = ubicacionInicial;
      _capasListas = true;
      await _actualizarCapas();
      if (mounted && identical(mapa, _mapa)) _cambiarEstilo();
    } on Exception {
      _mostrarError(mapa, 'No se pudieron cargar las capas del campus.');
    }
  }

  Future<void> _actualizarCapas() async {
    final mapa = _mapa;
    if (mapa == null || !_capasListas) return;
    _pendiente = true;
    if (_actualizando) return;
    _actualizando = true;
    try {
      while (_pendiente && mounted && identical(mapa, _mapa) && _capasListas) {
        _pendiente = false;
        final pines = _datosEdificios();
        final ruta = _datosRuta();
        final ubicacion = _datosUbicacion();
        if (_pinesEnMapa != pines) {
          await mapa.setStyleSourceProperty(_edificios, 'data', pines);
          _pinesEnMapa = pines;
        }
        if (!mounted || !identical(mapa, _mapa)) break;
        if (_rutaEnMapa != ruta) {
          await mapa.setStyleSourceProperty(_ruta, 'data', ruta);
          _rutaEnMapa = ruta;
        }
        if (!mounted || !identical(mapa, _mapa)) break;
        if (_ubicacionEnMapa != ubicacion) {
          await mapa.setStyleSourceProperty(_ubicacion, 'data', ubicacion);
          _ubicacionEnMapa = ubicacion;
        }
      }
    } on Exception {
      _mostrarError(mapa, 'No se pudieron actualizar las capas del campus.');
    } finally {
      _actualizando = false;
    }
  }

  Future<void> _cambiarEstilo() async {
    final mapa = _mapa;
    if (mapa == null ||
        !_capasListas ||
        _actualizando ||
        _estiloCargado == widget.estilo) {
      return;
    }
    _estiloCargado = widget.estilo;
    _capasListas = false;
    _pinesEnMapa = null;
    _rutaEnMapa = null;
    _ubicacionEnMapa = null;
    try {
      mapa.removeInteraction(_interaccionPines);
      await mapa.loadStyleURI(_estiloCargado);
    } on Exception {
      _mostrarError(mapa, 'No se pudo cambiar el estilo del mapa.');
    }
  }

  @override
  void didUpdateWidget(MapaMapbox oldWidget) {
    super.didUpdateWidget(oldWidget);
    final cambioSeleccion =
        oldWidget.seleccionado?.id != widget.seleccionado?.id;
    final cambioUbicacion = oldWidget.posicion != widget.posicion;
    final cambioEstilo = oldWidget.estilo != widget.estilo;
    if (_mapa == null) {
      if (cambioSeleccion) _viewportInicial = _viewport();
      if (cambioEstilo) _estiloCargado = widget.estilo;
      return;
    }
    if (cambioSeleccion ||
        cambioUbicacion ||
        !listEquals(oldWidget.edificios, widget.edificios) ||
        !listEquals(oldWidget.geometriaRuta, widget.geometriaRuta)) {
      _actualizarCapas().then((_) {
        if (mounted) _cambiarEstilo();
      });
    } else if (cambioEstilo) {
      _cambiarEstilo();
    }
    final cambioMargen = oldWidget.margenInferior != widget.margenInferior;
    if (cambioUbicacion && widget.posicion != null) {
      _mover(centro: widget.posicion!.coordenadas, zoom: 17);
    } else if (widget.geografia.puntoEdificio(widget.seleccionado)
        case final punto?
        when cambioSeleccion || (cambioMargen && widget.margenInferior > 0)) {
      _mover(centro: punto, zoom: 17);
    } else if (cambioMargen) {
      _mover();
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
      final camara = CameraOptions(
        center: centro == null ? null : _punto(centro),
        zoom: destino.clamp(kZoomMinimo, kZoomMaximo).toDouble(),
        padding: MbxEdgeInsets(
          top: 0,
          left: 0,
          bottom: widget.margenInferior,
          right: 0,
        ),
      );
      if (MediaQuery.disableAnimationsOf(context)) {
        await mapa.setCamera(camara);
      } else {
        await mapa.flyTo(camara, MapAnimationOptions(duration: 300));
      }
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
          styleUri: _estiloCargado,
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
          ubicar: widget.onUbicar,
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
                        _estiloCargado = widget.estilo;
                        _pinesEnMapa = null;
                        _rutaEnMapa = null;
                        _ubicacionEnMapa = null;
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
