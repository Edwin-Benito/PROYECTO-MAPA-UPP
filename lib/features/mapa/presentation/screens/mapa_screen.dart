import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

import 'package:potro_mapa/core/config/app_config.dart';
import 'package:potro_mapa/core/tema/tema.dart';

import '../../domain/entities/edificio.dart';
import '../viewmodels/mapa_viewmodel.dart';
import '../widgets/buscador_flotante.dart';
import '../widgets/estilos_mapa.dart';
import '../widgets/geografia_campus.dart';
import '../widgets/mapa_mapbox.dart';
import '../widgets/mapa_raster.dart';
import '../widgets/plataforma_mapa.dart';
import '../widgets/selector_capas.dart';
import '../widgets/tarjeta_edificios.dart';

final _geografiaCampusProvider = FutureProvider(
  (_) => GeografiaCampus.cargar(rootBundle),
);

/// Pantalla principal del mapa interactivo de la UPP.
class MapaScreen extends ConsumerStatefulWidget {
  const MapaScreen({super.key});

  @override
  ConsumerState<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends ConsumerState<MapaScreen> {
  late EstiloMapa _estilo =
      usaSdkMapbox || AppConfig.mapboxAccessToken.isNotEmpty
      ? EstiloMapa.calles
      : EstiloMapa.openStreetMap;
  String? _seleccionadoId;

  void _seleccionar(Edificio edificio) =>
      setState(() => _seleccionadoId = edificio.id);

  Future<void> _elegirEstilo() async {
    final estilo = await showModalBottomSheet<EstiloMapa>(
      context: context,
      builder: (_) => SelectorCapas(seleccionado: _estilo),
    );
    if (mounted && estilo != null) setState(() => _estilo = estilo);
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = ref.watch(mapaViewModelProvider);
    final geografia = ref.watch(_geografiaCampusProvider);
    final edificios = [
      for (final edificio in catalogo.value ?? const <Edificio>[])
        if (edificio.codigo.toUpperCase() != 'CAMPUS') edificio,
    ];
    final seleccionado = edificios
        .where((e) => e.id == _seleccionadoId)
        .firstOrNull;
    final estiloMapbox = switch (_estilo) {
      EstiloMapa.satelite => MapboxStyles.SATELLITE,
      EstiloMapa.relieve => MapboxStyles.OUTDOORS,
      _ => MapboxStyles.MAPBOX_STREETS,
    };

    return Scaffold(
      appBar: AppBar(
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        title: const Text('Mapa UPP'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _elegirEstilo,
            tooltip: 'Capas del mapa',
            icon: const Icon(Icons.layers_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (usaSdkMapbox && AppConfig.mapboxAccessToken.isEmpty)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Configura un token público de Mapbox para mostrar el mapa.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                else
                  geografia.when(
                    data: (datos) => usaSdkMapbox
                        ? MapaMapbox(
                            key: ValueKey(estiloMapbox),
                            estilo: estiloMapbox,
                            edificios: edificios,
                            geografia: datos,
                            seleccionado: seleccionado,
                            onSeleccionar: _seleccionar,
                          )
                        : MapaRaster(
                            capa: capaPorEstilo(_estilo),
                            edificios: edificios,
                            geografia: datos,
                            seleccionado: seleccionado,
                            onSeleccionar: _seleccionar,
                          ),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => const Center(
                      child: Text('No se pudo cargar la geografía del campus.'),
                    ),
                  ),
                const Positioned(top: 12, left: 12, child: BuscadorFlotante()),
                if (catalogo.isLoading && edificios.isEmpty)
                  const Align(
                    alignment: Alignment.topCenter,
                    child: LinearProgressIndicator(),
                  ),
                if (catalogo.hasError && edificios.isEmpty)
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 34),
                      child: FilledButton(
                        onPressed: () => ref.invalidate(mapaViewModelProvider),
                        child: const Text('Reintentar catálogo'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (edificios.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: TarjetaEdificios(
                edificios: edificios,
                seleccionadoId: seleccionado?.id,
                onSeleccionar: _seleccionar,
              ),
            ),
        ],
      ),
    );
  }
}
