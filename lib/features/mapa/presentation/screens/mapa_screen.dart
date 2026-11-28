import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/tema/tema.dart';
import '../../data/ubicacion/ubicacion_movil.dart';
import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
import '../viewmodels/mapa_viewmodel.dart';
import '../widgets/buscador_flotante.dart';
import '../widgets/capa_selector.dart';
import '../widgets/estilos_mapa.dart';
import '../widgets/geografia_campus.dart';
import '../widgets/mapa_mapbox.dart';
import '../widgets/selector_capas.dart';
import '../widgets/tarjeta_edificios.dart';

final _geografiaCampusProvider = FutureProvider(
  (_) => GeografiaCampus.cargar(rootBundle),
);

class MapaScreen extends ConsumerStatefulWidget {
  const MapaScreen({super.key, this.edificioSolicitado});

  final String? edificioSolicitado;

  @override
  ConsumerState<MapaScreen> createState() => _MapaScreenState();
}

class _MapaScreenState extends ConsumerState<MapaScreen> {
  EstiloMapa _estilo = EstiloMapa.calles;
  String? _solicitudAtendida;
  bool _panelAbierto = false;
  bool _ubicando = false;
  OrigenGps? _posicion;
  Timer? _caducidad;

  @override
  void dispose() {
    _caducidad?.cancel();
    super.dispose();
  }

  Future<void> _seleccionar(Edificio edificio) async {
    ref.read(edificioSeleccionadoProvider.notifier).seleccionar(edificio.id);
    if (_panelAbierto) return;
    setState(() => _panelAbierto = true);
    if (!MediaQuery.disableAnimationsOf(context)) {
      HapticFeedback.selectionClick();
    }
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
            ? AnimationStyle.noAnimation
            : null,
        builder: (_) => Consumer(
          builder: (context, ref, _) {
            final id = ref.watch(edificioSeleccionadoProvider);
            final actual =
                ref
                    .watch(edificiosCampusProvider)
                    .value
                    ?.where((e) => e.id == id)
                    .firstOrNull ??
                edificio;
            return CapaSelector(key: ValueKey(actual.id), edificio: actual);
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _panelAbierto = false);
    }
  }

  void _abrirSolicitud(List<Edificio>? edificios) {
    final id = widget.edificioSolicitado;
    if (id == null) {
      _solicitudAtendida = null;
      return;
    }
    if (id == _solicitudAtendida || edificios == null) return;
    _solicitudAtendida = id;
    final edificio = edificios.where((e) => e.id == id).firstOrNull;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || widget.edificioSolicitado != id) return;
      if (edificio != null) {
        await _seleccionar(edificio);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('El edificio no está disponible en el catálogo.'),
          ),
        );
      }
      if (mounted &&
          widget.edificioSolicitado == id &&
          GoRouter.of(context).routeInformationProvider.value.uri.path ==
              '/mapa') {
        context.replace('/mapa');
      }
    });
  }

  Future<void> _elegirEstilo() async {
    final estilo = await showModalBottomSheet<EstiloMapa>(
      context: context,
      builder: (_) => SelectorCapas(seleccionado: _estilo),
    );
    if (mounted && estilo != null) setState(() => _estilo = estilo);
  }

  Future<void> _ubicar() async {
    setState(() => _ubicando = true);
    try {
      final posicion = await ref.read(ubicacionMovilProvider).obtenerActual();
      if (mounted) {
        setState(() => _posicion = posicion);
        _caducidad?.cancel();
        _caducidad = Timer(
          posicion.fecha
              .add(const Duration(seconds: 30))
              .difference(DateTime.now()),
          () {
            if (mounted) setState(() => _posicion = null);
          },
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Ubicación obtenida · precisión de ${posicion.precisionMetros.round()} m',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensajeUbicacion(error))));
      }
    } finally {
      if (mounted) setState(() => _ubicando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogo = ref.watch(edificiosCampusProvider);
    final geografia = ref.watch(_geografiaCampusProvider);
    final edificios = catalogo.value ?? const <Edificio>[];
    final id = ref.watch(edificioSeleccionadoProvider);
    final seleccionado = edificios.where((e) => e.id == id).firstOrNull;
    final tieneToken = AppConfig.mapboxAccessToken.isNotEmpty;
    _abrirSolicitud(catalogo.value);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        title: const Text('Mapa UPP'),
        actions: [
          IconButton(
            onPressed: tieneToken ? _elegirEstilo : null,
            tooltip: 'Capas del mapa',
            icon: const Icon(Icons.layers_outlined),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, espacio) => Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (!tieneToken)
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
                      data: (datos) => LayoutBuilder(
                        builder: (context, caja) => MapaMapbox(
                          estilo: _estilo.uri,
                          edificios: edificios,
                          geografia: datos,
                          seleccionado: seleccionado,
                          onSeleccionar: _seleccionar,
                          posicion: _posicion,
                          onUbicar: _ubicando ? null : _ubicar,
                          margenInferior: _panelAbierto
                              ? caja.maxHeight * .5
                              : 0,
                        ),
                      ),
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (_, _) => Center(
                        child: TextButton(
                          onPressed: () =>
                              ref.invalidate(_geografiaCampusProvider),
                          child: const Text('Reintentar carga del mapa'),
                        ),
                      ),
                    ),
                  const Positioned(
                    top: 10,
                    left: 12,
                    child: BuscadorFlotante(),
                  ),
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
                          onPressed: () =>
                              ref.invalidate(mapaViewModelProvider),
                          child: const Text('Reintentar catálogo'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (edificios.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: espacio.maxHeight * .44,
                  ),
                  child: TarjetaEdificios(
                    edificios: edificios,
                    seleccionadoId: id,
                    onSeleccionar: _seleccionar,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
