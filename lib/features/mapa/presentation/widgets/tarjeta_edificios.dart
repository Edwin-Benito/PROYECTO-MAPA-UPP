import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/tema/tema.dart';
import '../../../../core/tema/tema_mapa.dart';
import '../../domain/entities/edificio.dart';

/// Carrusel flotante de acceso a las plantas, sincronizado con el pin activo.
class TarjetaEdificios extends StatefulWidget {
  const TarjetaEdificios({
    super.key,
    required this.edificios,
    required this.onSeleccionar,
    this.seleccionadoId,
  });

  final List<Edificio> edificios;
  final String? seleccionadoId;
  final ValueChanged<Edificio> onSeleccionar;

  static double altura(TextScaler escala, double maximo) =>
      math.min(maximo, math.max(104, escala.scale(42) + 58));

  @override
  State<TarjetaEdificios> createState() => _TarjetaEdificiosState();
}

class _TarjetaEdificiosState extends State<TarjetaEdificios> {
  final _scroll = ScrollController();
  double _ancho = 0;
  bool _centrarSeleccion = true;

  @override
  void didUpdateWidget(covariant TarjetaEdificios oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seleccionadoId != widget.seleccionadoId ||
        !identical(oldWidget.edificios, widget.edificios)) {
      _centrarSeleccion = true;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _mostrarSeleccion() {
    final i = widget.edificios.indexWhere((e) => e.id == widget.seleccionadoId);
    if (i < 0 || !_scroll.hasClients) return;
    final offset = (i * (_ancho + TemaMapa.espacio)).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if ((_scroll.offset - offset).abs() < 1) return;
    final duracion = TemaMapa.transicion(context);
    if (duracion == Duration.zero) {
      _scroll.jumpTo(offset);
    } else {
      _scroll.animateTo(offset, duration: duracion, curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.edificios.isEmpty) return const SizedBox.shrink();
    final escala = MediaQuery.textScalerOf(context);
    final tipografia = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, caja) {
        final ancho = math.min(
          math.max(TemaMapa.toque, caja.maxWidth - 3 * TemaMapa.margen),
          escala.scale(250).clamp(250.0, 398.0),
        );
        if (_centrarSeleccion || _ancho != ancho) {
          _ancho = ancho;
          _centrarSeleccion = false;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _mostrarSeleccion();
          });
        }
        return SizedBox(
          height: TarjetaEdificios.altura(escala, caja.maxHeight),
          child: ListView.builder(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.hardEdge,
            padding: const EdgeInsets.symmetric(
              horizontal: TemaMapa.margen,
              vertical: TemaMapa.margen,
            ),
            itemCount: widget.edificios.length,
            itemExtent: ancho + TemaMapa.espacio,
            itemBuilder: (context, index) {
              final edificio = widget.edificios[index];
              final seleccionado = edificio.id == widget.seleccionadoId;
              return Padding(
                padding: const EdgeInsetsDirectional.only(
                  end: TemaMapa.espacio,
                ),
                child: Semantics(
                  selected: seleccionado,
                  hint: 'Ver plantas',
                  child: Tooltip(
                    message:
                        '${edificio.nombre} · ${edificio.codigo}\nVer plantas',
                    excludeFromSemantics: true,
                    child: AnimatedContainer(
                      duration: TemaMapa.transicion(context),
                      decoration: BoxDecoration(
                        color: seleccionado ? TemaMapa.moradoSuave : fondo,
                        borderRadius: TemaMapa.forma,
                        border: Border.all(
                          color: seleccionado ? moradoUpp : borde,
                        ),
                        boxShadow: const [TemaMapa.sombra],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: TemaMapa.forma,
                          onTap: () => widget.onSeleccionar(edificio),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: TemaMapa.margen,
                            ),
                            child: Row(
                              children: [
                                DecoratedBox(
                                  decoration: const BoxDecoration(
                                    color: TemaMapa.acentoSuave,
                                    borderRadius: TemaMapa.forma,
                                  ),
                                  child: SizedBox.square(
                                    dimension: 38,
                                    child: Icon(
                                      seleccionado
                                          ? Icons.location_on_outlined
                                          : Icons.apartment,
                                      color: moradoUpp,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: TemaMapa.espacio),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          edificio.nombre,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: tipografia.titleSmall
                                              ?.copyWith(
                                                color: tinta,
                                                fontWeight: FontWeight.w700,
                                              ),
                                        ),
                                      ),
                                      Flexible(
                                        child: Text(
                                          edificio.codigo,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: tipografia.labelMedium
                                              ?.copyWith(color: moradoUpp),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: TemaMapa.espacio),
                                const Icon(
                                  Icons.chevron_right,
                                  color: moradoUpp,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
