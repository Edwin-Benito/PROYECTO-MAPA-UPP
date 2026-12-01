import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/tema/tema.dart';
import '../../../../core/tema/tema_mapa.dart';
import '../../../../core/utils/etiquetas.dart';
import '../../../../core/utils/texto_busqueda.dart';
import '../../../busqueda/domain/entities/resultado_busqueda.dart';
import '../../../busqueda/presentation/viewmodels/busqueda_viewmodel.dart';
import '../../../busqueda/presentation/widgets/buscador_texto.dart';
import '../../../busqueda/presentation/widgets/filtro_chips.dart';
import '../../../espacio/presentation/viewmodels/espacio_viewmodel.dart';
import '../../data/routing/accesos_ruta.dart';
import '../../data/ubicacion/ubicacion_movil.dart';
import '../../data/routing/routing_providers.dart';
import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
import '../viewmodels/mapa_viewmodel.dart';
import '../viewmodels/ruta_viewmodel.dart';

void mostrarPreparacionRuta(
  BuildContext context,
  DestinoCatalogo destino, {
  VoidCallback? cerrarPanel,
}) {
  final router = GoRouter.of(context);
  final ruta = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(rutaViewModelProvider.notifier);
  FocusScope.of(context).unfocus();
  ruta.abrir(destino);
  cerrarPanel?.call();
  router.go('/mapa');
}

DestinoCatalogo destinoDeResultado(ResultadoBusqueda resultado) =>
    DestinoCatalogo(
      edificioId: resultado.edificioId ?? resultado.id,
      nombre: resultado.nombre,
      edificio: resultado.edificio,
      tipo: resultado.tipo,
      categoria: resultado.categoria,
      espacioId: resultado.categoria == 'edificio' ? null : resultado.id,
      espacioPadreId: resultado.espacioPadreId,
      nivel: resultado.piso,
      piso:
          resultado.pisoNombre ??
          (resultado.piso == null ? null : etiquetaNivel(resultado.piso)),
    );

DestinoCatalogo _destinoEdificio(Edificio edificio) => DestinoCatalogo(
  edificioId: edificio.id,
  nombre: edificio.nombre,
  tipo: edificio.codigo,
);

final _resultadosDestino = FutureProvider.autoDispose
    .family<List<ResultadoBusqueda>, ({String consulta, String filtros})>(
      (ref, criterios) => ref.watch(buscarGlobalProvider)(
        criterios.consulta,
        categorias: criterios.filtros.isEmpty
            ? null
            : criterios.filtros.split(','),
        limite: 30,
      ),
      retry: (_, _) => null,
    );

enum _Campo { origen, destino }

/// Panel no modal. El mapa permanece montado y visible durante la preparación.
class PanelRuta extends ConsumerStatefulWidget {
  static const campoOrigenKey = ValueKey('campo-origen-ruta');
  static const campoDestinoKey = ValueKey('campo-destino-ruta');

  const PanelRuta({
    super.key,
    this.scrollController,
    this.compacto = false,
    this.expandido = false,
    this.minimizar,
    this.expandir,
    this.preparar,
    this.medir,
    this.onBusqueda,
  });

  final ScrollController? scrollController;
  final bool compacto, expandido;
  final VoidCallback? minimizar, expandir, preparar;
  final void Function(double altura, bool compacto)? medir;
  final ValueChanged<bool>? onBusqueda;

  @override
  ConsumerState<PanelRuta> createState() => _PanelRutaState();
}

class _PanelRutaState extends ConsumerState<PanelRuta> {
  final _scrollPropio = ScrollController();
  ScrollController get _scroll => widget.scrollController ?? _scrollPropio;
  _Campo? _campo;
  String _consulta = '';
  Set<String> _filtros = {};

  @override
  void dispose() {
    _scrollPropio.dispose();
    super.dispose();
  }

  void _volverArriba() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _editar(_Campo? campo) {
    if (campo == null) FocusScope.of(context).unfocus();
    setState(() {
      _campo = campo;
      _consulta = '';
      _filtros = {};
    });
    _volverArriba();
    widget.onBusqueda?.call(campo != null);
    if (campo == null) {
      widget.preparar?.call();
    } else if (widget.onBusqueda == null) {
      widget.expandir?.call();
    }
  }

  Future<void> _usarGps() async {
    FocusScope.of(context).unfocus();
    await ref.read(rutaViewModelProvider.notifier).usarGps();
    if (mounted &&
        _campo == _Campo.origen &&
        ref.read(posicionActualProvider).value != null) {
      _editar(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final estado = ref.watch(rutaViewModelProvider);
    final modelo = ref.read(rutaViewModelProvider.notifier);
    final campo = widget.compacto ? null : _campo;
    final gps = estado.origenGps
        ? ref.watch(posicionActualProvider)
        : const AsyncData<OrigenGps?>(null);
    final compacto = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TiradorRuta(),
        _CabeceraRuta(
          titulo: estado.paso != null ? 'Guiado activo' : 'Destino',
          volver: null,
          cerrar: modelo.cerrar,
          minimizar: null,
          expandir: widget.expandir,
        ),
        _RutaMinimizada(
          estado: estado,
          abrir: widget.preparar,
          iniciar: () {
            modelo.iniciarGuiado();
            widget.preparar?.call();
            _volverArriba();
          },
        ),
      ],
    );
    return Material(
      color: fondo,
      child: SafeArea(
        top: false,
        bottom: false,
        child: CustomScrollView(
          controller: _scroll,
          shrinkWrap: widget.scrollController == null,
          keyboardDismissBehavior: campo == null
              ? ScrollViewKeyboardDismissBehavior.onDrag
              : ScrollViewKeyboardDismissBehavior.manual,
          slivers: [
            if (widget.medir != null)
              SliverToBoxAdapter(
                child: ExcludeFocus(
                  child: Offstage(
                    child: TickerMode(
                      enabled: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TemaMapa.margen,
                        ),
                        child: _MedirPanel(
                          notificar: (altura) =>
                              widget.medir!(altura + TemaMapa.espacio, true),
                          child: compacto,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                TemaMapa.margen,
                0,
                TemaMapa.margen,
                TemaMapa.espacio,
              ),
              sliver: SliverToBoxAdapter(
                child: widget.compacto
                    ? compacto
                    : _MedirPanel(
                        notificar: campo != null || widget.medir == null
                            ? null
                            : (altura) => widget.medir!(
                                altura + TemaMapa.espacio,
                                false,
                              ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.minimizar != null) const _TiradorRuta(),
                            _CabeceraRuta(
                              titulo: switch (campo) {
                                _Campo.origen => 'Buscar origen',
                                _Campo.destino => 'Buscar destino',
                                null
                                    when estado.paso != null &&
                                        estado.paso ==
                                            estado
                                                    .ruta
                                                    .value!
                                                    .instrucciones
                                                    .length -
                                                1 =>
                                  'Llegada',
                                null when estado.paso != null => 'Guiado a pie',
                                null
                                    when estado.motorLocal ==
                                        FaseMotorLocal.inicializando =>
                                  'Preparando motor offline',
                                null when estado.ruta.isLoading =>
                                  'Calculando ruta',
                                null when estado.ruta.value != null =>
                                  'Vista previa',
                                null => 'Cómo llegar',
                              },
                              volver: campo == null
                                  ? null
                                  : () => _editar(null),
                              cerrar: modelo.cerrar,
                              minimizar: widget.minimizar,
                              expandir: campo == null && !widget.expandido
                                  ? widget.expandir
                                  : null,
                            ),
                            if (rutasDePrueba)
                              const Text('Prueba técnica · accesos pendientes'),
                            if (campo != null) ...[
                              if (campo == _Campo.origen) ...[
                                ListTile(
                                  leading: const Icon(
                                    Icons.my_location,
                                    color: moradoUpp,
                                  ),
                                  title: const Text('Mi ubicación actual'),
                                  subtitle: gps.isLoading
                                      ? const LinearProgressIndicator(
                                          semanticsLabel:
                                              'Obteniendo ubicación',
                                        )
                                      : gps.error != null
                                      ? Text(mensajeUbicacion(gps.error!))
                                      : null,
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: TemaMapa.forma,
                                  ),
                                  tileColor: TemaMapa.moradoSuave,
                                  minTileHeight: TemaMapa.toque,
                                  onTap: gps.isLoading ? null : _usarGps,
                                ),
                                const SizedBox(height: TemaMapa.espacio),
                              ],
                              Theme(
                                data: Theme.of(context).copyWith(
                                  inputDecorationTheme: Theme.of(context)
                                      .inputDecorationTheme
                                      .copyWith(
                                        filled: true,
                                        fillColor: superficie,
                                      ),
                                ),
                                child: BuscadorTexto(
                                  key: ValueKey(campo),
                                  etiqueta: 'Aulas, edificios y profesores',
                                  onChanged: (texto) =>
                                      setState(() => _consulta = texto),
                                ),
                              ),
                              ChipTheme(
                                data: ChipTheme.of(context).copyWith(
                                  side: const BorderSide(color: borde),
                                  selectedColor: TemaMapa.acentoSuave,
                                  backgroundColor: superficie,
                                  checkmarkColor: moradoUpp,
                                  labelStyle: Theme.of(context)
                                      .textTheme
                                      .labelLarge
                                      ?.copyWith(color: tinta),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: FiltroChips(
                                  categorias: const [
                                    'edificio',
                                    ...kCategoriasEspacio,
                                    'cubiculo',
                                  ],
                                  seleccionadas: _filtros,
                                  onSeleccionada: (filtros) => setState(
                                    () => _filtros = filtros.toSet(),
                                  ),
                                ),
                              ),
                            ] else if (estado.paso != null)
                              _Guiado(
                                estado: estado,
                                avanzar: () {
                                  modelo.avanzar();
                                  _volverArriba();
                                },
                                finalizar: () {
                                  modelo.finalizarGuiado();
                                  _volverArriba();
                                },
                              )
                            else ...[
                              if (estado.ruta.value case final ruta?)
                                _VistaPrevia(
                                  ruta: ruta,
                                  destino: estado.destino!,
                                  iniciar: () {
                                    modelo.iniciarGuiado();
                                    widget.preparar?.call();
                                    _volverArriba();
                                  },
                                ),
                              if (estado.ruta.value != null)
                                _ResumenRuta(estado: estado),
                              Stack(
                                children: [
                                  const PositionedDirectional(
                                    start: 20,
                                    top: TemaMapa.toque,
                                    bottom: TemaMapa.toque,
                                    width: 1,
                                    child: ColoredBox(color: borde),
                                  ),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _CampoRuta(
                                        icono: Icons.trip_origin,
                                        controlKey: PanelRuta.campoOrigenKey,
                                        etiqueta: 'Origen',
                                        valor: estado.origenCatalogo,
                                        ayuda: estado.origenGps
                                            ? 'Mi ubicación'
                                            : 'Buscar espacio o edificio',
                                        editar: () => _editar(_Campo.origen),
                                      ),
                                      const SizedBox(height: TemaMapa.espacio),
                                      _CampoRuta(
                                        icono: Icons.flag_outlined,
                                        controlKey: PanelRuta.campoDestinoKey,
                                        etiqueta: 'Destino',
                                        valor: estado.destino,
                                        ayuda: 'Buscar espacio o edificio',
                                        editar: () => _editar(_Campo.destino),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  if (estado.origenCatalogo != null &&
                                      estado.destino != null)
                                    OutlinedButton.icon(
                                      onPressed: modelo.intercambiar,
                                      icon: const Icon(Icons.swap_vert),
                                      label: const Text('Intercambiar'),
                                    ),
                                ],
                              ),
                              if (gps.isLoading)
                                const LinearProgressIndicator(
                                  semanticsLabel: 'Obteniendo ubicación',
                                ),
                              if (gps.error case final error?)
                                _EstadoGps(
                                  mensaje: mensajeUbicacion(error),
                                  recuperar: () => _editar(_Campo.origen),
                                ),
                              if (gps.value case final posicion?)
                                if (ref
                                        .watch(coberturaPreviaRutaProvider)
                                        ?.contiene(posicion.coordenadas) ==
                                    false) ...[
                                  _EstadoGps(
                                    mensaje: 'Tu ubicación está fuera del extracto peatonal.',
                                    recuperar: () => _editar(_Campo.origen),
                                  ),
                                ],
                              if (estado.ruta.value == null)
                                _ResumenRuta(estado: estado),
                            ],
                          ],
                        ),
                      ),
              ),
            ),
            if (campo != null)
              _ResultadosSelector(
                consulta: _consulta,
                filtros: _filtros,
                seleccion: campo == _Campo.origen
                    ? estado.origenCatalogo
                    : estado.destino,
                seleccionar: (destino) {
                  _editar(null);
                  if (campo == _Campo.origen) {
                    modelo.elegirOrigen(destino);
                  } else {
                    modelo.elegirDestino(destino);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _TiradorRuta extends StatelessWidget {
  const _TiradorRuta();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.only(top: TemaMapa.espacio),
      child: DecoratedBox(
        decoration: BoxDecoration(color: borde, borderRadius: TemaMapa.forma),
        child: SizedBox(width: 36, height: 4),
      ),
    ),
  );
}

// Mide el contenido completo aunque la hoja solo muestre una parte.
class _MedirPanel extends SingleChildRenderObjectWidget {
  const _MedirPanel({required this.notificar, required super.child});

  final ValueChanged<double>? notificar;

  @override
  _MedidaPanel createRenderObject(BuildContext context) =>
      _MedidaPanel(notificar);

  @override
  void updateRenderObject(BuildContext context, _MedidaPanel renderObject) {
    renderObject.notificar = notificar;
    renderObject.markNeedsLayout();
  }
}

class _MedidaPanel extends RenderProxyBox {
  _MedidaPanel(this.notificar);

  ValueChanged<double>? notificar;

  @override
  void performLayout() {
    super.performLayout();
    final callback = notificar;
    if (callback == null) return;
    final alto = size.height;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (attached && identical(callback, notificar)) callback(alto);
    });
  }
}

class _CampoRuta extends StatelessWidget {
  const _CampoRuta({
    required this.icono,
    this.controlKey,
    required this.etiqueta,
    required this.ayuda,
    required this.valor,
    required this.editar,
  });

  final IconData icono;
  final Key? controlKey;
  final String etiqueta, ayuda;
  final DestinoCatalogo? valor;
  final VoidCallback editar;

  @override
  Widget build(BuildContext context) {
    final seleccion = valor;
    return ListTile(
      key: controlKey,
      minTileHeight: 48,
      shape: TemaMapa.contorno(),
      tileColor: superficie,
      trailing: const Icon(Icons.chevron_right),
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icono, color: Theme.of(context).colorScheme.primary),
      title: Text(etiqueta, style: Theme.of(context).textTheme.labelMedium),
      subtitle: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            seleccion?.nombre ?? ayuda,
            style: Theme.of(context).textTheme.titleSmall,
          ),
          if (seleccion != null && seleccion.contexto.isNotEmpty)
            Text(seleccion.contexto),
        ],
      ),
      onTap: editar,
    );
  }
}

class _CabeceraRuta extends StatelessWidget {
  const _CabeceraRuta({
    required this.titulo,
    required this.volver,
    required this.cerrar,
    required this.minimizar,
    required this.expandir,
  });

  final String titulo;
  final VoidCallback? volver, minimizar, expandir;
  final VoidCallback cerrar;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (volver != null)
        _control(
          onPressed: volver,
          tooltip: 'Volver a la preparación',
          icon: const Icon(Icons.arrow_back),
        ),
      Expanded(
        child: Semantics(
          header: true,
          child: Text(
            titulo,
            style: Theme.of(context).textTheme.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
      if (minimizar != null)
        _control(
          onPressed: minimizar,
          tooltip: 'Minimizar ruta',
          icon: const Icon(Icons.keyboard_arrow_down),
        ),
      if (expandir != null)
        _control(
          onPressed: expandir,
          tooltip: 'Expandir ruta',
          icon: const Icon(Icons.keyboard_arrow_up),
        ),
      _control(
        onPressed: cerrar,
        tooltip: 'Cerrar navegación',
        icon: const Icon(Icons.close),
      ),
    ],
  );
  Widget _control({
    required VoidCallback? onPressed,
    required String tooltip,
    required Icon icon,
  }) => SizedBox.square(
    dimension: TemaMapa.toque,
    child: IconButton(onPressed: onPressed, tooltip: tooltip, icon: icon),
  );
}

class _RutaMinimizada extends StatelessWidget {
  const _RutaMinimizada({
    required this.estado,
    required this.abrir,
    required this.iniciar,
  });

  final EstadoRuta estado;
  final VoidCallback? abrir;
  final VoidCallback iniciar;

  @override
  Widget build(BuildContext context) {
    final ruta = estado.ruta.value;
    final destino = estado.destino?.nombre ?? 'Selecciona un destino';
    final estilo = Theme.of(context).textTheme;
    final paso = estado.paso;
    if (ruta != null && paso != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(destino, style: estilo.titleMedium),
          Wrap(
            spacing: TemaMapa.separacion,
            children: [
              Text('Paso ${paso + 1} de ${ruta.instrucciones.length}'),
              Text('${_distancia(estado.distanciaRestante!)} restantes'),
            ],
          ),
          const SizedBox(height: TemaMapa.espacio),
          _ProgresoRuta(paso: paso, total: ruta.instrucciones.length),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(destino, style: estilo.titleMedium),
        if (estado.ruta.isLoading)
          const LinearProgressIndicator(semanticsLabel: 'Calculando ruta'),
        if (ruta != null)
          Wrap(
            spacing: TemaMapa.separacion,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _MetricasRuta(ruta: ruta),
              FilledButton(
                style: TemaMapa.accion(principal: true),
                onPressed: iniciar,
                child: const Text('Iniciar guiado'),
              ),
            ],
          )
        else if (!estado.ruta.isLoading)
          TextButton(onPressed: abrir, child: const Text('Preparar ruta')),
      ],
    );
  }
}

class _MetricasRuta extends StatelessWidget {
  const _MetricasRuta({required this.ruta});

  final ResultadoRuta ruta;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: TemaMapa.espacio,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Icon(Icons.directions_walk, color: moradoUpp),
      Text(
        _tiempo(ruta.duracion),
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(color: moradoUpp, fontWeight: FontWeight.w700),
      ),
      Text(_distancia(ruta.distanciaMetros)),
    ],
  );
}

class _ProgresoRuta extends StatelessWidget {
  const _ProgresoRuta({required this.paso, required this.total});
  final int paso, total;

  @override
  Widget build(BuildContext context) => LinearProgressIndicator(
    value: (paso + 1) / total,
    color: moradoUpp,
    backgroundColor: TemaMapa.moradoSuave,
    semanticsLabel: 'Paso ${paso + 1} de $total',
  );
}

class _ResultadosSelector extends ConsumerWidget {
  const _ResultadosSelector({
    required this.filtros,
    required this.consulta,
    required this.seleccionar,
    required this.seleccion,
  });

  final Set<String> filtros;
  final String consulta;
  final ValueChanged<DestinoCatalogo> seleccionar;
  final DestinoCatalogo? seleccion;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogo = ref.watch(edificiosCampusProvider);
    final edificios = catalogo.value ?? const <Edificio>[];
    final opciones = [
      for (final edificio in edificios)
        if ((filtros.isEmpty || filtros.contains('edificio')) &&
            coincideBusqueda('${edificio.nombre} ${edificio.codigo}', consulta))
          _destinoEdificio(edificio),
    ];
    final criterios = (
      consulta: consulta,
      filtros: (filtros.toList()..sort()).join(','),
    );
    final busqueda = ref.watch(_resultadosDestino(criterios));
    if (busqueda.value case final resultados?) {
      final ids = opciones.map((opcion) => opcion.edificioId).toSet();
      final seleccionables = resultados
          .where((r) => r.categoria == 'edificio' || r.edificioId != null)
          .map(destinoDeResultado);
      opciones.insertAll(0, seleccionables.where((d) => d.espacioId != null));
      opciones.addAll(
        seleccionables.where(
          (d) => d.espacioId == null && ids.add(d.edificioId),
        ),
      );
    }
    final carga =
        busqueda.isLoading || (catalogo.isLoading && edificios.isEmpty);
    final error = busqueda.hasError || (catalogo.hasError && edificios.isEmpty);
    return SliverList.builder(
      itemCount: opciones.length + 1,
      itemBuilder: (context, i) {
        if (i == opciones.length) {
          if (carga) {
            return const LinearProgressIndicator(semanticsLabel: 'Buscando');
          }
          if (error) {
            return TextButton(
              onPressed: () {
                if (busqueda.hasError) {
                  ref.invalidate(_resultadosDestino(criterios));
                }
                if (catalogo.hasError) ref.invalidate(mapaViewModelProvider);
              },
              child: const Text('Reintentar búsqueda'),
            );
          }
          return opciones.isEmpty
              ? const ListTile(title: Text('Sin coincidencias'))
              : const SizedBox.shrink();
        }
        final opcion = opciones[i];
        final activa =
            seleccion != null &&
            seleccion!.edificioId == opcion.edificioId &&
            seleccion!.espacioId == opcion.espacioId;
        return ListTile(
          selected: activa,
          selectedTileColor: TemaMapa.moradoSuave,
          minTileHeight: TemaMapa.toque,
          shape: const RoundedRectangleBorder(borderRadius: TemaMapa.forma),
          leading: CircleAvatar(
            backgroundColor: TemaMapa.acentoSuave,
            foregroundColor: moradoUpp,
            child: Icon(iconoCategoria(opcion.categoria)),
          ),
          trailing: activa ? const Icon(Icons.check, color: moradoUpp) : null,
          title: Text(opcion.nombre),
          subtitle: opcion.contexto.isEmpty ? null : Text(opcion.contexto),
          onTap: () => seleccionar(opcion),
        );
      },
    );
  }
}

class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({
    required this.ruta,
    required this.destino,
    required this.iniciar,
  });

  final ResultadoRuta ruta;
  final DestinoCatalogo destino;
  final VoidCallback iniciar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: TemaMapa.seccion),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: TemaMapa.moradoSuave,
        borderRadius: TemaMapa.forma,
      ),
      child: Padding(
        padding: const EdgeInsets.all(TemaMapa.margen),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _MetricasRuta(ruta: ruta),
            Text('Acceso exterior · ${destino.nombre}'),
            const SizedBox(height: TemaMapa.espacio),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: TemaMapa.accion(principal: true),
                onPressed: iniciar,
                child: const Text('Iniciar guiado'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ResumenRuta extends ConsumerWidget {
  const _ResumenRuta({required this.estado});

  final EstadoRuta estado;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modelo = ref.read(rutaViewModelProvider.notifier);
    final accesos = ref.watch(accesosRutaProvider);
    final edificios = ref.watch(edificiosCampusProvider);
    final puntos = accesos.value ?? {};
    final catalogo = edificios.value ?? const <Edificio>[];
    final cobertura = ref.watch(coberturaPreviaRutaProvider);
    final errorConfiguracion = ref.watch(configuracionRutaProvider);
    final usaMotorOffline = ref.watch(motorRutaProvider) == MotorRuta.offline;
    final cambioGrafo = ref.watch(cambioGrafoProvider);
    final ubicacion = estado.origenGps
        ? ref.watch(posicionActualProvider)
        : null;
    final gps = ubicacion?.value;
    final gpsUtilizable =
        gps != null &&
        (usaMotorOffline || cobertura?.contiene(gps.coordenadas) == true);
    final destino = estado.destino;
    final origen = estado.origenCatalogo;
    final ruta = estado.ruta.value;
    final datosCargando = accesos.isLoading || edificios.isLoading;
    final faltanAccesos =
        !datosCargando &&
        !accesos.hasError &&
        !edificios.hasError &&
        ((destino != null &&
                resolverAcceso(
                      catalogo,
                      puntos,
                      destino.edificioId,
                      nivel: destino.nivel,
                    ) ==
                    null) ||
            (origen != null &&
                resolverAcceso(
                      catalogo,
                      puntos,
                      origen.edificioId,
                      nivel: origen.nivel,
                    ) ==
                    null));
    final mismoEdificio = estado.mismoEdificio;
    final puedeCalcular =
        errorConfiguracion == null &&
        !faltanAccesos &&
        !datosCargando &&
        !accesos.hasError &&
        !edificios.hasError &&
        !mismoEdificio &&
        !cambioGrafo &&
        destino != null &&
        (origen != null ||
            gpsUtilizable ||
            (estado.origenGps &&
                gps == null &&
                ubicacion?.isLoading == false)) &&
        !estado.ruta.isLoading;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!mismoEdificio && errorConfiguracion != null)
          _Aviso(
            errorConfiguracion == TipoErrorRuta.configuracion
                ? 'El motor de rutas requiere una conexión configurada.'
                : ErrorRuta(errorConfiguracion).mensaje,
          ),
        if (!mismoEdificio && faltanAccesos)
          const _Aviso(
            'Acceso exterior pendiente de verificar para el origen o destino.',
          ),
        if (mismoEdificio)
          const _Aviso(
            'Origen y destino están en el mismo edificio. Consulta el catálogo; no hay una red interior validada.',
          ),
        if (cambioGrafo) const _Aviso('Cambiando el grafo offline.'),
        if (!mismoEdificio &&
            usaMotorOffline &&
            !cambioGrafo &&
            estado.motorLocal == FaseMotorLocal.disponible)
          const _Aviso('Motor offline disponible.'),
        if (datosCargando || estado.ruta.isLoading || cambioGrafo)
          LinearProgressIndicator(
            semanticsLabel: switch (estado.motorLocal) {
              _ when cambioGrafo => 'Cambiando el grafo offline',
              FaseMotorLocal.inicializando => 'Preparando motor offline',
              _ when ubicacion?.isLoading == true => 'Actualizando ubicación',
              _ when estado.ruta.isLoading => 'Calculando ruta',
              _ => 'Cargando accesos',
            },
          ),
        if (accesos.hasError || edificios.hasError)
          TextButton(
            onPressed: () {
              if (accesos.hasError) ref.invalidate(accesosRutaProvider);
              if (edificios.hasError) ref.invalidate(mapaViewModelProvider);
            },
            child: const Text('Reintentar carga de accesos'),
          ),
        if (estado.ruta.error case final error?)
          _Aviso(
            error is ErrorRuta
                ? error.mensaje
                : 'Ocurrió un error al calcular la ruta.',
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            if (!mismoEdificio)
              FilledButton(
                style: ruta == null ? null : TemaMapa.accion(principal: false),
                onPressed: puedeCalcular ? modelo.calcular : null,
                child: Text(
                  ruta == null && !estado.ruta.hasError
                      ? 'Calcular ruta'
                      : 'Volver a calcular',
                ),
              ),
            if (estado.ruta.isLoading || ruta != null || estado.ruta.hasError)
              TextButton(
                onPressed: modelo.cancelarRuta,
                child: Text(
                  estado.ruta.isLoading ? 'Cancelar cálculo' : 'Limpiar ruta',
                ),
              ),
          ],
        ),
        if (ruta != null) ...[
          const Divider(color: borde, thickness: 1),
          ExpansionTile(
            title: const Text('Ver instrucciones'),
            children: [
              for (final (i, instruccion) in ruta.instrucciones.indexed)
                ListTile(
                  title: Text('${i + 1}. ${instruccion.texto}'),
                  subtitle: Text(_distancia(instruccion.distanciaMetros)),
                ),
            ],
          ),
        ],
        if (origen?.espacioId != null)
          _IndicacionesInteriores(destino: origen!, esOrigen: true),
        if (destino?.espacioId != null)
          _IndicacionesInteriores(
            destino: destino!,
            mismoEdificio: mismoEdificio,
          ),
      ],
    );
  }
}

class _IndicacionesInteriores extends ConsumerStatefulWidget {
  const _IndicacionesInteriores({
    required this.destino,
    this.esOrigen = false,
    this.mismoEdificio = false,
  });

  final bool esOrigen, mismoEdificio;

  final DestinoCatalogo destino;

  @override
  ConsumerState<_IndicacionesInteriores> createState() =>
      _IndicacionesInterioresState();
}

class _IndicacionesInterioresState
    extends ConsumerState<_IndicacionesInteriores> {
  bool _abierto = false;

  @override
  Widget build(BuildContext context) {
    final destino = widget.destino;
    final provider = detalleEspacioProvider(destino.detalleId!);
    final registradas = destino.indicaciones?.trim() ?? '';
    final detalle = _abierto && registradas.isEmpty
        ? ref.watch(provider)
        : null;
    final texto = registradas.isNotEmpty
        ? registradas
        : detalle?.value?.accesos?.trim();
    return ExpansionTile(
      onExpansionChanged: (abierto) => setState(() => _abierto = abierto),
      title: Text(
        widget.esOrigen
            ? 'Referencia de salida · ${destino.nombre}'
            : 'Indicaciones interiores · ${destino.nombre}',
      ),
      subtitle: Text(
        widget.mismoEdificio
            ? 'Información del catálogo'
            : widget.esOrigen
            ? 'Consulta la referencia del lugar antes del tramo exterior'
            : 'Después de llegar al acceso exterior',
      ),
      children: _abierto
          ? [
              if (detalle?.isLoading == true)
                const LinearProgressIndicator(
                  semanticsLabel: 'Cargando indicaciones interiores',
                )
              else if (detalle?.hasError == true)
                TextButton(
                  onPressed: () => ref.invalidate(provider),
                  child: const Text('Reintentar indicaciones interiores'),
                )
              else
                ListTile(
                  title: Text(
                    texto == null || texto.isEmpty
                        ? 'El catálogo aún no tiene indicaciones para este espacio.'
                        : texto,
                  ),
                ),
            ]
          : const [],
    );
  }
}

class _Guiado extends StatelessWidget {
  const _Guiado({
    required this.estado,
    required this.avanzar,
    required this.finalizar,
  });

  final EstadoRuta estado;
  final VoidCallback avanzar;
  final VoidCallback finalizar;

  @override
  Widget build(BuildContext context) {
    final pasos = estado.ruta.value!.instrucciones;
    final indice = estado.paso!;
    final ultimo = indice == pasos.length - 1;
    final destino = estado.destino!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(destino.nombre, style: Theme.of(context).textTheme.titleMedium),
        if (destino.contexto.isNotEmpty) Text(destino.contexto),
        const SizedBox(height: TemaMapa.separacion),
        AnimatedSwitcher(
          duration: TemaMapa.transicion(context),
          child: _TarjetaManiobra(
            key: ValueKey(indice),
            maniobra: pasos[indice],
            siguiente: ultimo ? null : pasos[indice + 1].texto,
          ),
        ),
        const SizedBox(height: TemaMapa.separacion),
        _ProgresoRuta(paso: indice, total: pasos.length),
        const SizedBox(height: 4),
        Wrap(
          spacing: TemaMapa.separacion,
          children: [
            Text('Paso ${indice + 1} de ${pasos.length}'),
            Text('${_distancia(estado.distanciaRestante!)} restantes'),
          ],
        ),
        const SizedBox(height: TemaMapa.separacion),
        Wrap(
          spacing: 8,
          children: [
            if (!ultimo)
              FilledButton(
                style: TemaMapa.accion(principal: true),
                onPressed: avanzar,
                child: const Text('Confirmar paso'),
              ),
            TextButton(
              style: TextButton.styleFrom(
                minimumSize: const Size(TemaMapa.toque, TemaMapa.toque),
                visualDensity: VisualDensity.standard,
                tapTargetSize: MaterialTapTargetSize.padded,
              ),
              onPressed: finalizar,
              child: const Text('Finalizar guiado'),
            ),
          ],
        ),
        if (destino.espacioId != null)
          _IndicacionesInteriores(destino: destino),
      ],
    );
  }
}

IconData iconoManiobra(int? tipo) => switch (tipo) {
  1 || 2 || 3 => Icons.trip_origin,
  4 || 5 || 6 => Icons.flag_outlined,
  8 || 17 || 22 => Icons.straight,
  9 || 23 => Icons.turn_slight_right,
  10 || 11 || 18 || 20 => Icons.turn_right,
  12 => Icons.u_turn_right,
  13 => Icons.u_turn_left,
  14 || 15 || 19 || 21 => Icons.turn_left,
  16 || 24 => Icons.turn_slight_left,
  26 || 27 => Icons.donut_large,
  39 => Icons.elevator_outlined,
  40 => Icons.stairs_outlined,
  _ => Icons.directions_walk,
};

class _TarjetaManiobra extends StatelessWidget {
  const _TarjetaManiobra({
    super.key,
    required this.maniobra,
    required this.siguiente,
  });
  final InstruccionRuta maniobra;
  final String? siguiente;

  @override
  Widget build(BuildContext context) {
    final texto = Theme.of(context).textTheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: TemaMapa.moradoSuave,
          borderRadius: TemaMapa.forma,
        ),
        child: Padding(
          padding: const EdgeInsets.all(TemaMapa.separacion),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: TemaMapa.separacion,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CircleAvatar(
                    backgroundColor: moradoUpp,
                    foregroundColor: fondo,
                    child: Icon(iconoManiobra(maniobra.tipo)),
                  ),
                  Text(
                    siguiente == null
                        ? 'Llegada al acceso exterior'
                        : _distancia(maniobra.distanciaMetros),
                    style: texto.headlineSmall?.copyWith(
                      color: moradoUpp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(maniobra.texto, style: texto.titleMedium),
              if (siguiente case final instruccion?) ...[
                const Divider(color: borde, thickness: 1),
                Text('Siguiente', style: texto.labelMedium),
                Text(instruccion),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EstadoGps extends StatelessWidget {
  const _EstadoGps({required this.mensaje, required this.recuperar});
  final String mensaje;
  final VoidCallback recuperar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: TemaMapa.espacio),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: TemaMapa.acentoSuave,
        borderRadius: TemaMapa.forma,
      ),
      child: Padding(
        padding: const EdgeInsets.all(TemaMapa.separacion),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.location_searching, color: moradoUpp),
            Semantics(liveRegion: true, child: Text(mensaje)),
            TextButton(
              onPressed: recuperar,
              child: const Text('Cambiar origen'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Aviso extends StatelessWidget {
  const _Aviso(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Semantics(liveRegion: true, child: Text(texto)),
  );
}

String _distancia(double metros) => metros < 1000
    ? '${metros.round()} m'
    : '${(metros / 1000).toStringAsFixed(1)} km';

String _tiempo(Duration duracion) => duracion < const Duration(minutes: 1)
    ? '${duracion.inSeconds} s'
    : '${(duracion.inSeconds / 60).ceil()} min';
