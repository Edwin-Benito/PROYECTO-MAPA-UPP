import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';

/// Carrusel de acceso a las plantas de cada edificio.
class TarjetaEdificios extends StatelessWidget {
  const TarjetaEdificios({
    super.key,
    required this.edificios,
    required this.onSeleccionar,
    this.seleccionadoId,
  });

  final List<Edificio> edificios;
  final String? seleccionadoId;
  final ValueChanged<Edificio> onSeleccionar;

  static const _margen = 12.0;
  static const _rellenoVertical = 8.0;
  static const _nombre = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  @override
  Widget build(BuildContext context) {
    if (edificios.isEmpty) return const SizedBox.shrink();

    final escala = MediaQuery.textScalerOf(context);
    final estilo = DefaultTextStyle.of(context).style.merge(_nombre);
    final medidor = TextPainter(
      text: TextSpan(text: 'M', style: estilo),
      textDirection: Directionality.of(context),
      textScaler: escala,
    )..layout();
    final altoLinea = medidor.height;
    medidor.dispose();

    return LayoutBuilder(
      builder: (context, caja) {
        final anchoDisponible = math.max(0.0, caja.maxWidth - 2 * _margen);
        final ancho = math.min(
          anchoDisponible,
          escala.scale(240).clamp(240.0, 440.0),
        );
        final alto = caja.constrainHeight(
          math.max(96, 3 * altoLinea + 2 * _rellenoVertical),
        );
        final lineas = ((alto - 2 * _rellenoVertical) / altoLinea)
            .floor()
            .clamp(1, 3);

        return SizedBox(
          height: alto,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: _margen),
            itemCount: edificios.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final edificio = edificios[index];
              final seleccionado = edificio.id == seleccionadoId;
              final acento = seleccionado ? fondo : moradoUpp;
              const forma = BorderRadius.all(Radius.circular(16));

              return SizedBox(
                width: ancho,
                child: Semantics(
                  selected: seleccionado,
                  hint: 'Ver plantas',
                  child: Tooltip(
                    message:
                        '${edificio.nombre} · ${edificio.codigo}\nVer plantas',
                    excludeFromSemantics: true,
                    child: Material(
                      color: seleccionado ? moradoUpp : fondo,
                      borderRadius: forma,
                      elevation: 4,
                      shadowColor: Colors.black.withValues(alpha: 0.18),
                      child: InkWell(
                        borderRadius: forma,
                        onTap: () => onSeleccionar(edificio),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: _rellenoVertical,
                          ),
                          child: Row(
                            children: [
                              Container(
                                constraints: BoxConstraints(
                                  minWidth: 44,
                                  maxWidth: math.max(44, ancho * .28),
                                  minHeight: 44,
                                ),
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                decoration: BoxDecoration(
                                  color: acento.withValues(
                                    alpha: seleccionado ? .16 : .10,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  edificio.codigo,
                                  textAlign: TextAlign.center,
                                  maxLines: lineas,
                                  overflow: TextOverflow.ellipsis,
                                  style: estilo.copyWith(
                                    color: acento,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  edificio.nombre,
                                  maxLines: lineas,
                                  overflow: TextOverflow.ellipsis,
                                  style: estilo.copyWith(
                                    color: seleccionado ? fondo : tinta,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.chevron_right, color: acento),
                            ],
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
