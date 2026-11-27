import 'plataforma_mapa.dart';

import 'package:flutter/material.dart';

import 'package:potro_mapa/core/config/app_config.dart';
import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/estilos_mapa.dart';

/// Hoja inferior para elegir la capa base del mapa.
///
/// Devuelve el [EstiloMapa] seleccionado o `null` si el usuario cierra sin
/// cambiar. Las capas de Mapbox se deshabilitan si falta el token.
class SelectorCapas extends StatelessWidget {
  /// Estilo activo actualmente.
  final EstiloMapa seleccionado;

  const SelectorCapas({super.key, required this.seleccionado});

  @override
  Widget build(BuildContext context) {
    final capas = capasMapaDisponibles().where(
      (capa) => !usaSdkMapbox || capa.estilo != EstiloMapa.openStreetMap,
    );
    final tieneToken = AppConfig.mapboxAccessToken.isNotEmpty;

    return Material(
      color: fondo,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: borde,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: moradoUpp.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.layers_outlined,
                      color: moradoUpp,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Capas del mapa',
                          style: TextStyle(
                            color: tinta,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Elige cómo quieres ver el campus',
                          style: TextStyle(color: gris, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close, color: gris),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1, color: borde),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                children: [
                  for (final capa in capas)
                    _OpcionCapa(
                      capa: capa,
                      activa: capa.estilo == seleccionado,
                      habilitada: !capa.requiereToken || tieneToken,
                      onTap: () => Navigator.of(context).pop(capa.estilo),
                    ),
                  if (!tieneToken) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9EF),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: doradoUpp.withValues(alpha: 0.4),
                        ),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: doradoUpp, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Agrega MAPBOX_ACCESS_TOKEN en config.env para '
                              'usar las capas Calles, Satélite y Relieve.',
                              style: TextStyle(
                                color: tinta,
                                fontSize: 12,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 6),
                  const Text(
                    'Satélite y calles: © Mapbox. OpenStreetMap: '
                    '© OpenStreetMap contributors.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: gris, fontSize: 10.5, height: 1.3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fila seleccionable de una capa.
class _OpcionCapa extends StatelessWidget {
  final CapaMapa capa;
  final bool activa;
  final bool habilitada;
  final VoidCallback onTap;

  const _OpcionCapa({
    required this.capa,
    required this.activa,
    required this.habilitada,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = habilitada ? capa.color : gris;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: activa ? color.withValues(alpha: 0.10) : superficie,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: habilitada ? onTap : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: activa ? color : borde,
                width: activa ? 1.6 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: habilitada ? 0.12 : 0.06),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(capa.icono, color: color, size: 23),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            capa.nombre,
                            style: TextStyle(
                              color: habilitada ? tinta : gris,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (capa.requiereToken) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: doradoUpp.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: const Text(
                                'Mapbox',
                                style: TextStyle(
                                  color: doradoUpp,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        habilitada
                            ? capa.descripcion
                            : 'Falta MAPBOX_ACCESS_TOKEN',
                        style: const TextStyle(color: gris, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (activa)
                  Icon(Icons.check_circle, color: color, size: 22)
                else
                  Icon(
                    habilitada
                        ? Icons.radio_button_unchecked
                        : Icons.lock_outline,
                    color: gris,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
