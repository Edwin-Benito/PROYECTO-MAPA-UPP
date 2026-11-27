import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';

/// Carrusel horizontal de edificios del campus.
///
/// Permite seleccionar un edificio sin tener que tocar su pin en el mapa.
/// Se coloca en la parte inferior de la pantalla del mapa.
class TarjetaEdificios extends StatelessWidget {
  final List<Edificio> edificios;
  final String? seleccionadoId;
  final ValueChanged<Edificio> onSeleccionar;

  const TarjetaEdificios({
    super.key,
    required this.edificios,
    required this.onSeleccionar,
    this.seleccionadoId,
  });

  @override
  Widget build(BuildContext context) {
    if (edificios.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: edificios.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final edificio = edificios[index];
          final seleccionado = edificio.id == seleccionadoId;

          return Material(
            color: seleccionado ? moradoUpp : fondo,
            borderRadius: BorderRadius.circular(16),
            elevation: 4,
            shadowColor: Colors.black.withValues(alpha: 0.18),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onSeleccionar(edificio),
              child: Container(
                width: 210,
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: seleccionado
                            ? fondo.withValues(alpha: 0.16)
                            : moradoUpp.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        edificio.codigo,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: seleccionado ? fondo : moradoUpp,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            edificio.nombre,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: seleccionado ? fondo : tinta,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.place_outlined,
                                size: 13,
                                color: seleccionado
                                    ? fondo.withValues(alpha: 0.8)
                                    : gris,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Ver en el mapa',
                                style: TextStyle(
                                  color: seleccionado
                                      ? fondo.withValues(alpha: 0.8)
                                      : gris,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
