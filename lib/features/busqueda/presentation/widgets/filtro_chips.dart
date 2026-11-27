import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/utils/etiquetas.dart';

/// Chips de categoría seleccionables con selección múltiple.
///
/// Es un widget controlado: la selección vigente llega en [seleccionadas] y
/// cada toque notifica la nueva lista en [onSeleccionada]. El chip "Todas"
/// limpia los filtros.
class FiltroChips extends StatelessWidget {
  /// Categorías disponibles (claves de la base de datos).
  final List<String> categorias;

  /// Categorías seleccionadas actualmente.
  final Set<String> seleccionadas;

  /// Notifica la nueva selección completa.
  final ValueChanged<List<String>> onSeleccionada;

  const FiltroChips({
    super.key,
    required this.categorias,
    required this.seleccionadas,
    required this.onSeleccionada,
  });

  void _alternar(String categoria) {
    final nuevas = {...seleccionadas};
    if (!nuevas.remove(categoria)) {
      nuevas.add(categoria);
    }
    onSeleccionada(nuevas.toList(growable: false));
  }

  @override
  Widget build(BuildContext context) {
    final sinFiltros = seleccionadas.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Filtrar por categoría',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: tinta,
              ),
            ),
            const Spacer(),
            if (!sinFiltros)
              Text(
                '${seleccionadas.length} activo(s)',
                style: const TextStyle(
                  fontSize: 12,
                  color: doradoUpp,
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilterChip(
              label: const Text('Todas'),
              selected: sinFiltros,
              onSelected: (_) => onSeleccionada(const []),
              backgroundColor: superficie,
              selectedColor: moradoUpp,
              checkmarkColor: fondo,
              labelStyle: TextStyle(
                color: sinFiltros ? fondo : moradoUpp,
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
              side: const BorderSide(color: borde),
              visualDensity: VisualDensity.compact,
            ),
            for (final categoria in categorias)
              FilterChip(
                avatar: Icon(
                  iconoCategoria(categoria),
                  size: 16,
                  color: seleccionadas.contains(categoria)
                      ? fondo
                      : colorCategoria(categoria),
                ),
                label: Text(etiquetaCategoria(categoria)),
                selected: seleccionadas.contains(categoria),
                onSelected: (_) => _alternar(categoria),
                backgroundColor: superficie,
                selectedColor: colorCategoria(categoria),
                checkmarkColor: fondo,
                labelStyle: TextStyle(
                  color: seleccionadas.contains(categoria) ? fondo : tinta,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
                side: const BorderSide(color: borde),
                visualDensity: VisualDensity.compact,
              ),
          ],
        ),
      ],
    );
  }
}
