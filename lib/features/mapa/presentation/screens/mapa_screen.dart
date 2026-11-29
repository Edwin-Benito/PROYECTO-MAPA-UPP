import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/tema/tema.dart';
import '../../../../core/tema/tema_mapa.dart';
import '../../data/routing/routing_providers.dart';
import '../../data/ubicacion/ubicacion_movil.dart';
import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
import '../viewmodels/mapa_viewmodel.dart';
import '../viewmodels/ruta_viewmodel.dart';
import '../widgets/capa_selector.dart';
import '../widgets/estilos_mapa.dart';
import '../widgets/geografia_campus.dart';
import '../widgets/mapa_mapbox.dart';
import '../widgets/hoja_ruta.dart';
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
  late final AppLifecycleListener _vida;
  late final PosicionActual _gps;
  ValueListenable<TickerModeData>? _ramaActiva;
  OrigenGps? _centrarGps;
  Timer? _asentarHoja;
  double _alturaHoja = 0;

  void _medirHoja(double altura) {
    _asentarHoja?.cancel();
    if ((_alturaHoja - altura).abs() < 1) return;
    _asentarHoja = Timer(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _alturaHoja = altura);
    });
  }

  @override
  void initState() {
    super.initState();
    _gps = ref.read(posicionActualProvider.notifier);
    _vida = AppLifecycleListener(onStateChange: _presenciaGps);
  }

  bool get _mapaVisible => _ramaActiva?.value.enabled ?? true;

  void _presenciaGps([AppLifecycleState? estado]) {
    _gps.presencia(
      visible: _mapaVisible,
      activo:
          (estado ?? WidgetsBinding.instance.lifecycleState) ==
          AppLifecycleState.resumed,
    );
    if (!_mapaVisible || estado == AppLifecycleState.paused) _gps.suspender();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final rama = TickerMode.getValuesNotifier(context);
    if (_ramaActiva != rama) {
      _ramaActiva?.removeListener(_presenciaTrasLayout);
      _ramaActiva = rama..addListener(_presenciaTrasLayout);
    }
    _presenciaTrasLayout();
  }

  void _presenciaTrasLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _presenciaGps();
    });
  }

  @override
  void dispose() {
    _vida.dispose();
    _ramaActiva?.removeListener(_presenciaTrasLayout);
    // Riverpod no permite publicar estado mientras se desmonta la pantalla.
    final gps = _gps;
    Future.microtask(gps.salirDelMapa);
    _asentarHoja?.cancel();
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
    await ref.read(posicionActualProvider.notifier).obtener();
    if (!mounted) return;
    final resultado = ref.read(posicionActualProvider);
    final cobertura = ref.read(coberturaPreviaRutaProvider);
    final gps = resultado.value;
    final campus = ref.read(_geografiaCampusProvider).value;
    final mensaje = switch (resultado.error) {
      final error? => mensajeUbicacion(error),
      null when gps != null && cobertura?.contiene(gps.coordenadas) == false => 'Tu ubicación está fuera del extracto peatonal. Puedes elegir un espacio como origen.',
      null
          when gps != null &&
              cobertura?.contiene(gps.coordenadas) == true &&
              campus?.contiene(gps.coordenadas) == false =>
        'Tu ubicación está fuera del campus, dentro del extracto peatonal.',
      _ => null,
    };
    if (gps != null) setState(() => _centrarGps = gps);
    if (mensaje != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(mensaje)));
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
    final preparando = ref.watch(rutaViewModelProvider.select((e) => e.activo));
    final teclado = View.of(context).viewInsets.bottom > 0;
    _abrirSolicitud(catalogo.value);

    return Scaffold(
      appBar: preparando && teclado && MediaQuery.sizeOf(context).height < 400
          ? null
          : AppBar(
              backgroundColor: fondo,
              foregroundColor: tinta,
              surfaceTintColor: Colors.transparent,
              title: Text(
                'Mapa UPP',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: moradoUpp),
              ),
              actions: [
                IconButton(
                  onPressed: tieneToken ? _elegirEstilo : null,
                  tooltip: 'Capas del mapa',
                  icon: const Icon(Icons.layers_outlined),
                ),
                const SizedBox(width: TemaMapa.espacio),
              ],
            ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, espacio) {
            final lateral =
                preparando &&
                espacio.maxWidth >= 500 &&
                MediaQuery.orientationOf(context) == Orientation.landscape;
            final anchoHoja = lateral
                ? math.min(440.0, espacio.maxWidth * .56)
                : espacio.maxWidth;
            final escala = MediaQuery.textScalerOf(context);
            final altoCarrusel = edificios.isEmpty
                ? 0.0
                : TarjetaEdificios.altura(escala, espacio.maxHeight * .42);
            final altoAcciones = math.max(
              TemaMapa.toque,
              escala.scale(21) + 2 * TemaMapa.espacio,
            );
            final altoExplorar = altoCarrusel + altoAcciones + TemaMapa.margen;
            final margenInferior = _panelAbierto
                ? espacio.maxHeight * .5
                : preparando
                ? lateral
                      ? 0.0
                      : math.min(
                          espacio.maxHeight,
                          _alturaHoja == 0
                              ? espacio.maxHeight * .48
                              : _alturaHoja,
                        )
                : altoExplorar;
            final margenLateral = lateral ? anchoHoja + TemaMapa.espacio : 0.0;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (!tieneToken)
                  Align(
                    alignment: Alignment(lateral ? -.9 : 0, -.94),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: espacio.maxWidth * (lateral ? .36 : .8),
                      ),
                      child: const Text(
                        'Configura un token público de Mapbox para mostrar el mapa.',
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                else
                  geografia.when(
                    data: (datos) => Consumer(
                      builder: (context, ref, _) {
                        final geometria = ref.watch(
                          rutaViewModelProvider.select(
                            (e) => e.ruta.value?.geometria,
                          ),
                        );
                        final ubicacion = ref.watch(posicionActualProvider);
                        return MapaMapbox(
                          estilo: _estilo.uri,
                          edificios: edificios,
                          geografia: datos,
                          seleccionado: seleccionado,
                          onSeleccionar: _seleccionar,
                          geometriaRuta: geometria ?? const [],
                          posicion: ubicacion.value,
                          centrarGps: _centrarGps,
                          ubicando: ubicacion.isLoading,
                          preparandoRuta: preparando,
                          onUbicar: ubicacion.isLoading ? null : _ubicar,
                          margenInferior: margenInferior,
                          margenLateral: margenLateral,
                        );
                      },
                    ),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => Align(
                      alignment: Alignment.topCenter,
                      child: TextButton(
                        onPressed: () =>
                            ref.invalidate(_geografiaCampusProvider),
                        child: const Text('Reintentar carga del mapa'),
                      ),
                    ),
                  ),
                if (!preparando)
                  Positioned(
                    bottom: TemaMapa.espacio,
                    left: 0,
                    right: 0,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: TemaMapa.margen,
                          ),
                          child: _AccionesMapa(
                            compactas:
                                espacio.maxWidth < 310 ||
                                escala.scale(14) > 23 && espacio.maxWidth < 415,
                            buscar: () => context.go('/busqueda'),
                            abrir: () {
                              _alturaHoja = 0;
                              ref.read(rutaViewModelProvider.notifier).abrir();
                            },
                          ),
                        ),
                        if (edificios.isNotEmpty)
                          SizedBox(
                            height: altoCarrusel,
                            child: TarjetaEdificios(
                              edificios: edificios,
                              seleccionadoId: id,
                              onSeleccionar: _seleccionar,
                            ),
                          ),
                      ],
                    ),
                  ),
                if (!preparando && catalogo.isLoading && edificios.isEmpty)
                  const Align(
                    alignment: Alignment.topCenter,
                    child: LinearProgressIndicator(
                      semanticsLabel: 'Cargando edificios',
                    ),
                  ),
                if (!preparando && catalogo.hasError && edificios.isEmpty)
                  Align(
                    alignment: Alignment.center,
                    child: FilledButton(
                      onPressed: () => ref.invalidate(mapaViewModelProvider),
                      child: const Text('Reintentar catálogo'),
                    ),
                  ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: anchoHoja,
                  child: AnimatedSwitcher(
                    duration: TemaMapa.transicion(context),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (actual, anteriores) => Stack(
                      fit: StackFit.expand,
                      children: [
                        for (final anterior in anteriores)
                          IgnorePointer(
                            child: ExcludeSemantics(child: anterior),
                          ),
                        if (actual != null) actual,
                      ],
                    ),
                    transitionBuilder: (child, animacion) => SlideTransition(
                      position: Tween(
                        begin: const Offset(0, .12),
                        end: Offset.zero,
                      ).animate(animacion),
                      child: child,
                    ),
                    child: preparando
                        ? HojaRuta(
                            tamanoMapa: Size(anchoHoja, espacio.maxHeight),
                            lateral: lateral,
                            onAltura: _medirHoja,
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AccionesMapa extends StatelessWidget {
  const _AccionesMapa({
    required this.compactas,
    required this.buscar,
    required this.abrir,
  });

  final bool compactas;
  final VoidCallback buscar, abrir;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (compactas)
        Tooltip(
          message: 'Buscar espacios',
          child: FilledButton(
            style: TemaMapa.accion(principal: false),
            onPressed: buscar,
            child: const Icon(Icons.search, semanticLabel: 'Buscar'),
          ),
        )
      else
        Flexible(
          child: FilledButton.icon(
            style: TemaMapa.accion(principal: false),
            onPressed: buscar,
            icon: const Icon(Icons.search),
            label: const Text('Buscar'),
          ),
        ),
      const SizedBox(width: TemaMapa.espacio),
      Flexible(
        child: FilledButton.icon(
          style: TemaMapa.accion(principal: true),
          onPressed: abrir,
          icon: const Icon(Icons.directions_outlined),
          label: const Text('Cómo llegar'),
        ),
      ),
    ],
  );
}
