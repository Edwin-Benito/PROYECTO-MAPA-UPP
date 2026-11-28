import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errores/mensajes_error.dart';
import '../../../busqueda/presentation/viewmodels/busqueda_viewmodel.dart';
import '../../../busqueda/presentation/widgets/buscador_texto.dart';
import '../../../busqueda/presentation/widgets/resultado_list_tile.dart';
import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
import '../viewmodels/mapa_viewmodel.dart';
import 'preparar_destino.dart';

/// Panel del edificio. Las plantas y sus espacios se consultan por separado.
class CapaSelector extends ConsumerStatefulWidget {
  const CapaSelector({super.key, required this.edificio});

  final Edificio edificio;

  @override
  ConsumerState<CapaSelector> createState() => _CapaSelectorState();
}

class _CapaSelectorState extends ConsumerState<CapaSelector> {
  String _consulta = '';

  @override
  Widget build(BuildContext context) {
    final edificio = widget.edificio;
    final provider = pisosEdificioProvider(edificio.id);
    final pisos = ref.watch(provider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .48,
      minChildSize: .3,
      maxChildSize: .94,
      builder: (context, scrollController) => SafeArea(
        top: false,
        child: CustomScrollView(
          controller: scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              sliver: SliverList.list(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.apartment_outlined),
                    title: Text(
                      edificio.nombre,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    subtitle: Text(edificio.codigo),
                    trailing: IconButton(
                      tooltip: 'Cerrar edificio',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton.tonalIcon(
                      icon: const Icon(Icons.directions),
                      label: const Text('Cómo llegar'),
                      onPressed: () => mostrarPreparacionRuta(
                        context,
                        DestinoCatalogo(
                          edificioId: edificio.id,
                          nombre: edificio.nombre,
                          espacioId: null,
                          piso: null,
                          indicaciones: null,
                        ),
                        cerrarPanel: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  BuscadorTexto(
                    etiqueta: 'Buscar dentro del edificio',
                    onChanged: (texto) => setState(() => _consulta = texto),
                  ),
                ],
              ),
            ),
            if (_consulta.isNotEmpty)
              SliverToBoxAdapter(
                child: _PaginaEspacios(
                  edificioId: edificio.id,
                  termino: _consulta,
                ),
              )
            else
              pisos.when(
                loading: () =>
                    const SliverToBoxAdapter(child: LinearProgressIndicator()),
                error: (error, _) => SliverToBoxAdapter(
                  child: _ErrorCatalogo(
                    error: error,
                    reintentar: () => ref.invalidate(provider),
                  ),
                ),
                data: (lista) => lista.isEmpty
                    ? const SliverToBoxAdapter(
                        child: ListTile(
                          title: Text(
                            'Este edificio no tiene plantas registradas',
                          ),
                        ),
                      )
                    : SliverList.builder(
                        itemCount: lista.length,
                        itemBuilder: (context, index) {
                          final piso = lista[index];
                          return _Planta(
                            key: ValueKey(piso.id),
                            nombre: piso.nombre,
                            pisoId: piso.id,
                          );
                        },
                      ),
              ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: MediaQuery.viewInsetsOf(context).bottom + 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Planta extends StatefulWidget {
  const _Planta({super.key, required this.nombre, required this.pisoId});

  final String nombre;
  final String pisoId;

  @override
  State<_Planta> createState() => _PlantaState();
}

class _PlantaState extends State<_Planta> {
  bool _cargada = false;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    maintainState: true,
    expansionAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    leading: const Icon(Icons.layers_outlined),
    title: Text(widget.nombre),
    onExpansionChanged: (abierta) {
      if (abierta && !_cargada) setState(() => _cargada = true);
    },
    children: [if (_cargada) _EspaciosPlanta(pisoId: widget.pisoId)],
  );
}

const _tamanoPagina = 25;

class _EspaciosPlanta extends StatefulWidget {
  const _EspaciosPlanta({required this.pisoId});

  final String pisoId;

  @override
  State<_EspaciosPlanta> createState() => _EspaciosPlantaState();
}

class _EspaciosPlantaState extends State<_EspaciosPlanta> {
  int _pagina = 0;

  void _moverPagina(int direccion) {
    setState(() => _pagina += direccion);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context);
    });
  }

  @override
  Widget build(BuildContext context) => _PaginaEspacios(
    pisoId: widget.pisoId,
    termino: '',
    desplazamiento: _pagina * _tamanoPagina,
    anterior: _pagina == 0 ? null : () => _moverPagina(-1),
    verMas: () => _moverPagina(1),
  );
}

class _PaginaEspacios extends ConsumerWidget {
  const _PaginaEspacios({
    this.edificioId,
    this.pisoId,
    required this.termino,
    this.desplazamiento = 0,
    this.verMas,
    this.anterior,
  });

  final String? edificioId;
  final String? pisoId;
  final String termino;
  final int desplazamiento;
  final VoidCallback? verMas;
  final VoidCallback? anterior;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = espaciosCatalogoProvider((
      edificioId: edificioId,
      pisoId: pisoId,
      termino: termino,
      limite: _tamanoPagina + 1,
      desplazamiento: desplazamiento,
    ));
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => _ErrorCatalogo(
            error: error,
            reintentar: () => ref.invalidate(provider),
          ),
          data: (resultados) => Column(
            children: [
              if (resultados.isEmpty)
                const ListTile(title: Text('No se encontraron espacios')),
              for (final resultado in resultados.take(_tamanoPagina))
                ResultadoListTile(
                  resultado: resultado,
                  cerrarPanel: () => Navigator.pop(context),
                ),
              if (anterior != null ||
                  (resultados.length > _tamanoPagina && verMas != null))
                Wrap(
                  spacing: 8,
                  children: [
                    if (anterior != null)
                      TextButton(
                        onPressed: anterior,
                        child: const Text('Anterior'),
                      ),
                    if (resultados.length > _tamanoPagina && verMas != null)
                      TextButton(
                        onPressed: verMas,
                        child: const Text('Ver más espacios'),
                      ),
                  ],
                )
              else if (resultados.length > _tamanoPagina && pisoId == null)
                const ListTile(
                  title: Text(
                    'Acota la búsqueda para ver coincidencias más específicas.',
                  ),
                ),
            ],
          ),
        );
  }
}

class _ErrorCatalogo extends StatelessWidget {
  const _ErrorCatalogo({required this.error, required this.reintentar});

  final Object error;
  final VoidCallback reintentar;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(mensajeAmigableError(error)),
    subtitle: Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(onPressed: reintentar, child: const Text('Reintentar')),
    ),
  );
}
