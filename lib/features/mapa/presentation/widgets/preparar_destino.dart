import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/texto_busqueda.dart';
import '../../../busqueda/presentation/widgets/buscador_texto.dart';
import '../../data/ubicacion/ubicacion_movil.dart';
import '../../domain/entities/edificio.dart';
import '../../domain/repositories/routing_service.dart';
import '../viewmodels/mapa_viewmodel.dart';

Future<void> mostrarPreparacionRuta(
  BuildContext context,
  DestinoCatalogo destino,
) => showModalBottomSheet<void>(
  context: context,
  useSafeArea: true,
  isScrollControlled: true,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null,
  builder: (_) => FractionallySizedBox(
    heightFactor: .9,
    child: _PrepararDestino(destino: destino),
  ),
);

class _PrepararDestino extends ConsumerStatefulWidget {
  const _PrepararDestino({required this.destino});

  final DestinoCatalogo destino;

  @override
  ConsumerState<_PrepararDestino> createState() => _PrepararDestinoState();
}

class _PrepararDestinoState extends ConsumerState<_PrepararDestino> {
  bool _buscandoEdificio = false;
  bool _ubicando = false;
  String _consulta = '';
  String? _estado;
  Edificio? _origenEdificio;
  OrigenGps? _origenGps;

  Future<void> _ubicar() async {
    setState(() {
      _ubicando = true;
      _buscandoEdificio = false;
      _origenEdificio = null;
      _origenGps = null;
      _estado = null;
    });
    try {
      final posicion = await ref.read(ubicacionMovilProvider).obtenerActual();
      if (mounted) setState(() => _origenGps = posicion);
    } catch (error) {
      if (mounted) setState(() => _estado = mensajeUbicacion(error));
    } finally {
      if (mounted) setState(() => _ubicando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final destino = widget.destino;
    final catalogo = ref.watch(edificiosCampusProvider);
    final edificios = catalogo.value
        ?.where((e) => coincideBusqueda('${e.nombre} ${e.codigo}', _consulta))
        .toList();
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverList.list(
              children: [
                Text(
                  'Cómo llegar',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(destino.nombre),
                  subtitle: destino.piso == null ? null : Text(destino.piso!),
                ),
                if (destino.indicaciones case final texto?
                    when texto.trim().isNotEmpty)
                  Text(texto),
                const SizedBox(height: 8),
                const Text(
                  'Las rutas peatonales estarán disponibles cuando se verifiquen los accesos y se integre el motor de rutas.',
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.my_location),
                  title: const Text('Mi ubicación actual'),
                  selected: _origenGps != null,
                  subtitle: _ubicando
                      ? const Text('Obteniendo una posición reciente…')
                      : _origenGps == null
                      ? null
                      : Text(
                          'Precisión aproximada: ${_origenGps!.precisionMetros.round()} m',
                        ),
                  onTap: _ubicando ? null : _ubicar,
                ),
                if (_estado case final mensaje?)
                  Text(
                    mensaje,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.apartment_outlined),
                  title: const Text('Elegir un edificio'),
                  selected: _origenEdificio != null,
                  subtitle: _origenEdificio == null
                      ? null
                      : Text(
                          '${_origenEdificio!.nombre} · Acceso exterior pendiente de verificar',
                        ),
                  onTap: _ubicando
                      ? null
                      : () => setState(() {
                          _buscandoEdificio = !_buscandoEdificio;
                          _consulta = '';
                          _origenGps = null;
                          _estado = null;
                        }),
                ),
                if (_buscandoEdificio)
                  BuscadorTexto(
                    etiqueta: 'Nombre o código del edificio',
                    retardo: Duration.zero,
                    onChanged: (texto) => setState(() => _consulta = texto),
                  ),
              ],
            ),
            if (_buscandoEdificio)
              if (edificios == null || edificios.isEmpty)
                SliverToBoxAdapter(
                  child: catalogo.isLoading
                      ? const LinearProgressIndicator()
                      : catalogo.hasError
                      ? TextButton(
                          onPressed: () =>
                              ref.invalidate(mapaViewModelProvider),
                          child: const Text('Reintentar catálogo'),
                        )
                      : const ListTile(
                          title: Text('No se encontraron edificios'),
                        ),
                )
              else
                SliverList.builder(
                  itemCount: edificios.length,
                  itemBuilder: (context, index) {
                    final edificio = edificios[index];
                    return ListTile(
                      title: Text(edificio.nombre),
                      subtitle: Text(edificio.codigo),
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        setState(() {
                          _origenEdificio = edificio;
                          _buscandoEdificio = false;
                        });
                      },
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}
