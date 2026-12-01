import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:latlong2/latlong.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' hide Size;

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/tema/tema_mapa.dart';

import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
import 'constantes_campus.dart';
import 'controles_mapa.dart';
import 'geografia_campus.dart';
import 'marcador_gps.dart';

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
    this.centrarGps,
    this.onUbicar,
    this.preparandoRuta = false,
    this.ubicando = false,
    this.margenInferior = 0,
    this.margenLateral = 0,
  });

  final String estilo;
  final List<Edificio> edificios;
  final GeografiaCampus geografia;
  final Edificio? seleccionado;
  final ValueChanged<Edificio> onSeleccionar;

  /// Geometría ya calculada por el proveedor de routing.
  final List<LatLng> geometriaRuta;
  final OrigenGps? posicion, centrarGps;
  final VoidCallback? onUbicar;
  final bool preparandoRuta, ubicando;
  final double margenInferior, margenLateral;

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
  static const _imagenGps = 'upp-caballo-gps';
  static final _caballo = crearImagenGps();
  static final _origen = crearImagenExtremoRuta(destino: false);
  static final _destino = crearImagenExtremoRuta(destino: true);
  static const _interaccionPines = 'upp-seleccionar-edificio';

  late String _estiloCargado = widget.estilo;
  String? _pinesEnMapa;
  String? _rutaEnMapa;
  String? _ubicacionEnMapa;
  String? _jsonPines, _jsonRuta, _jsonUbicacion;
  List<LatLng>? _rutaEncuadrada;
  int _ordenCamara = 0;
  VoidCallback? _camaraPendiente;
  StreamSubscription<MapContentGestureContext>? _pan, _zoom;

  void _soltarGestos() {
    unawaited(_pan?.cancel());
    unawaited(_zoom?.cancel());
    _pan = _zoom = null;
  }

  @override
  void dispose() {
    _camaraPendiente = null;
    _soltarGestos();
    super.dispose();
  }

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

  String _datosEdificios() => _jsonPines ??= _coleccion([
    for (final edificio in widget.edificios)
      if (widget.geografia.puntoEdificio(edificio) case final punto?)
        _feature('Point', _geo(punto), {
          'id': edificio.id,
          'codigo': edificio.codigo,
          'seleccionado': edificio.id == widget.seleccionado?.id,
        }),
  ]);

  String _datosRuta() => _jsonRuta ??= _coleccion([
    if (widget.geometriaRuta.length >= 2) ...[
      _feature('LineString', widget.geometriaRuta.map(_geo).toList()),
      _feature('Point', _geo(widget.geometriaRuta.first), {
        'extremo': 'origen',
      }),
      _feature('Point', _geo(widget.geometriaRuta.last), {
        'extremo': 'destino',
      }),
    ],
  ]);

  String _datosUbicacion() => _jsonUbicacion ??= _coleccion([
    if (widget.posicion case final posicion?) ...[
      _feature('Point', _geo(posicion.coordenadas)),
      _feature('Polygon', [
        anilloPrecision(
          posicion.coordenadas,
          posicion.precisionMetros,
        ).map(_geo).toList(),
      ]),
    ],
  ]);

  CameraViewportState _viewport() {
    final punto = widget.geografia.puntoEdificio(widget.seleccionado);
    return CameraViewportState(
      center: _punto(punto ?? kCentroCampus),
      zoom: punto == null ? kZoomCampus : 17,
    );
  }

  Future<void> _crearMapa(MapboxMap mapa) async {
    if (!mounted) return;
    _mapa = mapa;
    final ordenInicial = ++_ordenCamara;
    _soltarGestos();
    _pan = mapa.gestures.pan.gestureEvents.listen((_) => _gestoMapa());
    _zoom = mapa.gestures.zoom.gestureEvents.listen((_) => _gestoMapa());
    try {
      await mapa.setBounds(
        CameraBoundsOptions(minZoom: kZoomMinimo, maxZoom: kZoomMaximo),
      );
      await mapa.location.updateSettings(
        LocationComponentSettings(enabled: false),
      );
      await mapa.logo.updateSettings(
        LogoSettings(
          position: OrnamentPosition.TOP_LEFT,
          marginTop: 8,
          marginLeft: 8,
        ),
      );
      await mapa.attribution.updateSettings(
        AttributionSettings(
          position: OrnamentPosition.TOP_LEFT,
          marginTop: 8,
          marginLeft: 104,
        ),
      );
      await mapa.scaleBar.updateSettings(
        ScaleBarSettings(
          distanceUnits: DistanceUnits.METRIC,
          position: OrnamentPosition.TOP_LEFT,
          marginTop: 42,
          marginLeft: 8,
          ratio: .25,
        ),
      );
      await mapa.compass.updateSettings(
        CompassSettings(position: OrnamentPosition.TOP_LEFT, marginTop: 62),
      );
      if (widget.centrarGps case final p?
          when _camaraVigente(mapa, ordenInicial)) {
        _mover(centro: p.coordenadas, zoom: 17);
      }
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
          lineWidth: 1.5,
          lineDasharray: [3, 3],
          lineOpacity: .64,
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

      final ubicacionInicial = _datosUbicacion();
      await mapa.addSource(
        GeoJsonSource(id: _ubicacion, data: ubicacionInicial),
      );
      await mapa.addLayer(
        FillLayer(
          id: 'upp-precision-gps',
          sourceId: _ubicacion,
          filter: [
            '==',
            ['geometry-type'],
            'Polygon',
          ],
          fillColor: moradoUpp.toARGB32(),
          fillOpacity: .19,
          fillOutlineColor: moradoUpp.toARGB32(),
        ),
      );

      final rutaInicial = _datosRuta();
      await mapa.addSource(GeoJsonSource(id: _ruta, data: rutaInicial));
      await mapa.addLayer(
        LineLayer(
          id: 'upp-ruta-borde',
          sourceId: _ruta,
          filter: [
            '==',
            ['geometry-type'],
            'LineString',
          ],
          lineColor: const Color(0xFFFFFFFF).toARGB32(),
          lineWidth: 10,
          lineCap: LineCap.ROUND,
          lineJoin: LineJoin.ROUND,
        ),
      );
      await mapa.addLayer(
        LineLayer(
          id: 'upp-ruta-linea',
          sourceId: _ruta,
          filter: [
            '==',
            ['geometry-type'],
            'LineString',
          ],
          lineColor: moradoUpp.toARGB32(),
          lineWidth: 6,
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
      for (final (extremo, imagen) in [
        ('origen', _origen),
        ('destino', _destino),
      ]) {
        final id = 'upp-ruta-$extremo';
        await mapa.addImage(id, 3, await imagen);
        await mapa.addLayer(
          SymbolLayer(
            id: id,
            sourceId: _ruta,
            filter: [
              '==',
              ['get', 'extremo'],
              extremo,
            ],
            iconImage: id,
            iconAllowOverlap: true,
            iconIgnorePlacement: true,
          ),
        );
      }
      final imagen = await _caballo;
      if (!mounted || !identical(mapa, _mapa)) return;
      await mapa.addImage(_imagenGps, 3, imagen);
      await mapa.addLayer(
        SymbolLayer(
          id: 'upp-posicion',
          sourceId: _ubicacion,
          filter: [
            '==',
            ['geometry-type'],
            'Point',
          ],
          iconImage: _imagenGps,
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
        ),
      );
      _pinesEnMapa = pinesIniciales;
      _rutaEnMapa = rutaInicial;
      _ubicacionEnMapa = ubicacionInicial;
      _capasListas = true;
      await _actualizarCapas();
      if (mounted && identical(mapa, _mapa)) {
        _encuadrarRuta();
        _cambiarEstilo();
      }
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
    final cambioRuta = !identical(
      oldWidget.geometriaRuta,
      widget.geometriaRuta,
    );
    final cambioPines =
        cambioSeleccion ||
        !listEquals(oldWidget.edificios, widget.edificios) ||
        oldWidget.geografia != widget.geografia;
    if (cambioPines) _jsonPines = null;
    if (cambioUbicacion) _jsonUbicacion = null;
    if (cambioRuta) {
      _ordenCamara++;
      _jsonRuta = null;
      _rutaEncuadrada = null;
    }
    if (_mapa == null) {
      if (cambioSeleccion) _viewportInicial = _viewport();
      if (cambioEstilo) _estiloCargado = widget.estilo;
      return;
    }
    if (cambioPines || cambioUbicacion || cambioRuta) {
      _actualizarCapas().then((_) {
        if (mounted) _cambiarEstilo();
      });
    } else if (cambioEstilo) {
      _cambiarEstilo();
    }
    final recuperaEspacio =
        oldWidget.margenInferior - widget.margenInferior >= 32 ||
        oldWidget.margenLateral - widget.margenLateral >= 32;
    if (!identical(oldWidget.centrarGps, widget.centrarGps) &&
        widget.centrarGps != null) {
      _mover(centro: widget.centrarGps!.coordenadas, zoom: 17);
    } else if (widget.geometriaRuta.isNotEmpty) {
      if (cambioRuta || recuperaEspacio) _encuadrarRuta();
    } else if (cambioSeleccion) {
      final centro = widget.geografia.puntoEdificio(widget.seleccionado);
      if (centro != null) {
        _mover(centro: centro, zoom: 17);
      } else {
        _ordenCamara++;
      }
    }
  }

  bool _camaraVigente(MapboxMap mapa, int orden) =>
      mounted && identical(mapa, _mapa) && orden == _ordenCamara;

  void _programarCamara(
    Future<void> Function(MapboxMap mapa, int orden, Size tamano) operar,
  ) {
    final mapa = _mapa;
    if (!mounted || mapa == null) return;
    final orden = ++_ordenCamara;
    final framePendiente = _camaraPendiente != null;
    // didUpdateWidget puede ejecutarse antes de que el mapa tenga su nuevo tamaño.
    _camaraPendiente = () {
      if (!_camaraVigente(mapa, orden)) return;
      if (context.size case final tamano?) {
        unawaited(operar(mapa, orden, tamano));
      }
    };
    if (framePendiente) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final aplicar = _camaraPendiente;
      _camaraPendiente = null;
      aplicar?.call();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _encuadrarRuta() {
    final ruta = widget.geometriaRuta;
    if (ruta.length < 2 || identical(_rutaEncuadrada, ruta)) return;
    _programarCamara((mapa, orden, tamano) async {
      final padding = espacioEncuadreRuta(
        tamano,
        inferior: widget.margenInferior,
        lateral: widget.margenLateral,
      );
      if (padding == null) return;
      try {
        final camara = await mapa.cameraForCoordinatesPadding(
          ruta.map(_punto).toList(),
          CameraOptions(bearing: 0, pitch: 0),
          padding,
          19,
          null,
        );
        if (!mounted || !_camaraVigente(mapa, orden)) return;
        if (espacioEncuadreRuta(
              context.size ?? tamano,
              inferior: widget.margenInferior,
              lateral: widget.margenLateral,
            ) ==
            null) {
          return;
        }
        _rutaEncuadrada = ruta;
        await _aplicarCamara(mapa, camara, orden);
      } on Exception {
        if (_camaraVigente(mapa, orden)) {
          _mostrarError(mapa, 'No se pudo encuadrar la ruta.');
        }
      }
    });
  }

  Future<void> _aplicarCamara(
    MapboxMap mapa,
    CameraOptions camara,
    int orden,
  ) async {
    if (!_camaraVigente(mapa, orden)) return;
    await mapa.cancelCameraAnimation();
    if (!mounted || !_camaraVigente(mapa, orden)) return;
    final duracion = TemaMapa.transicion(context);
    if (duracion == Duration.zero) {
      await mapa.setCamera(camara);
    } else {
      await mapa.easeTo(
        camara,
        MapAnimationOptions(duration: duracion.inMilliseconds),
      );
    }
  }

  void _gestoMapa() {
    _ordenCamara++;
    _rutaEncuadrada = widget.geometriaRuta;
  }

  void _mover({LatLng? centro, double? zoom, double incremento = 0}) {
    _programarCamara((mapa, orden, tamano) async {
      try {
        final destino = zoom ?? (await mapa.getCameraState()).zoom + incremento;
        if (!_camaraVigente(mapa, orden)) return;
        final camara = CameraOptions(
          center: centro == null ? null : _punto(centro),
          zoom: destino.clamp(kZoomMinimo, kZoomMaximo).toDouble(),
          padding: MbxEdgeInsets(
            top: 0,
            left: 0,
            bottom: widget.margenInferior
                .clamp(0.0, tamano.height / 2)
                .toDouble(),
            right: widget.margenLateral.clamp(0.0, tamano.width / 2).toDouble(),
          ),
        );
        await _aplicarCamara(mapa, camara, orden);
      } on Exception {
        if (_camaraVigente(mapa, orden)) {
          _mostrarError(mapa, 'No se pudo mover la cámara.');
        }
      }
    });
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
          mostrarUbicacion:
              !widget.preparandoRuta || widget.geometriaRuta.isNotEmpty,
          ubicando: widget.ubicando,
          margenSuperior: 8,
          margenInferior: widget.margenInferior,
          margenLateral: widget.margenLateral,
          acercar: () => _mover(incremento: 1),
          alejar: () => _mover(incremento: -1),
          centrar: () {
            if (widget.geometriaRuta.isNotEmpty) {
              _rutaEncuadrada = null;
              _encuadrarRuta();
            } else {
              _mover(centro: kCentroCampus, zoom: kZoomCampus);
            }
          },
          etiquetaCentrar: widget.geometriaRuta.isEmpty
              ? 'Centrar campus'
              : 'Encuadrar recorrido',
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
                        _soltarGestos();
                        _mapa = null;
                        _estiloCargado = widget.estilo;
                        _pinesEnMapa = null;
                        _rutaEnMapa = null;
                        _rutaEncuadrada = null;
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

/// Área útil para encuadrar una ruta, con margen para atribuciones y controles.
MbxEdgeInsets? espacioEncuadreRuta(
  Size mapa, {
  required double inferior,
  required double lateral,
}) {
  final ancho = mapa.width - lateral;
  final alto = mapa.height - inferior;
  const borde = 16.0;
  const superior = 64.0;
  final controles = ancho >= 210 ? 54.0 : 0.0;
  if (ancho - 2 * borde - controles < 112 || alto - superior - borde < 120) {
    return null;
  }
  return MbxEdgeInsets(
    left: borde,
    right: borde + lateral + controles,
    top: superior,
    bottom: borde + inferior,
  );
}
