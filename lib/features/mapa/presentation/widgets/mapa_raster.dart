import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import 'package:potro_mapa/core/tema/tema.dart';

import '../../domain/entities/edificio.dart';
import 'constantes_campus.dart';
import 'controles_mapa.dart';
import 'geografia_campus.dart';
import 'estilos_mapa.dart';
import 'pin_edificio.dart';

/// Mapa para Linux, donde el plugin oficial de Mapbox carece de implementación.
class MapaRaster extends StatefulWidget {
  const MapaRaster({
    super.key,
    required this.capa,
    required this.edificios,
    required this.geografia,
    required this.seleccionado,
    required this.onSeleccionar,
  });

  final CapaMapa capa;
  final List<Edificio> edificios;
  final GeografiaCampus geografia;
  final Edificio? seleccionado;
  final ValueChanged<Edificio> onSeleccionar;

  @override
  State<MapaRaster> createState() => _MapaRasterState();
}

class _MapaRasterState extends State<MapaRaster> {
  final _control = MapController();

  @override
  void didUpdateWidget(MapaRaster oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seleccionado?.id == widget.seleccionado?.id) return;
    final punto = widget.geografia.puntoEdificio(widget.seleccionado);
    if (punto != null) _control.move(punto, 17);
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  void _zoom(double incremento) =>
      _control.move(_control.camera.center, _control.camera.zoom + incremento);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        FlutterMap(
          mapController: _control,
          options: MapOptions(
            initialCenter:
                widget.geografia.puntoEdificio(widget.seleccionado) ??
                kCentroCampus,
            initialZoom: widget.seleccionado == null ? kZoomCampus : 17,
            minZoom: kZoomMinimo,
            maxZoom: kZoomMaximo,
            cameraConstraint: CameraConstraint.containCenter(
              bounds: LatLngBounds.fromPoints(widget.geografia.limitesCamara),
            ),
          ),
          children: [
            TileLayer(
              key: ValueKey(widget.capa.estilo),
              urlTemplate: widget.capa.urlTemplate,
              userAgentPackageName: 'com.example.potro_mapa',
              maxNativeZoom: widget.capa.maxZoom,
            ),
            PolygonLayer(
              polygons: [
                Polygon(
                  points: widget.geografia.perimetro,
                  color: moradoUpp.withValues(alpha: 0.10),
                  borderColor: moradoUpp,
                  borderStrokeWidth: 3,
                  label: 'Campus UPP',
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                for (final edificio in widget.edificios)
                  if (widget.geografia.puntoEdificio(edificio)
                      case final punto?)
                    Marker(
                      point: punto,
                      width: 54,
                      height: 56,
                      alignment: Alignment.topCenter,
                      child: PinEdificio(
                        edificio: edificio,
                        seleccionado: edificio.id == widget.seleccionado?.id,
                        onTap: () => widget.onSeleccionar(edificio),
                      ),
                    ),
              ],
            ),
            RichAttributionWidget(
              attributions: [TextSourceAttribution(widget.capa.atribucion)],
            ),
          ],
        ),
        ControlesMapa(
          acercar: () => _zoom(1),
          alejar: () => _zoom(-1),
          centrar: () => _control.move(kCentroCampus, kZoomCampus),
        ),
      ],
    );
  }
}
