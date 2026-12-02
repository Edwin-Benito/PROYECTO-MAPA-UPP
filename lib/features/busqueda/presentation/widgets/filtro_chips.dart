import 'package:flutter/material.dart';

import '../../../../core/utils/etiquetas.dart';

class FiltroChips extends StatelessWidget {
  const FiltroChips({
    super.key,
    required this.categorias,
    required this.seleccionadas,
    required this.onSeleccionada,
  });

  final List<String> categorias;
  final Set<String> seleccionadas;
  final ValueChanged<List<String>> onSeleccionada;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 4),
    child: Row(
      children: [
        FilterChip(
          label: const Text('Todas'),
          selected: seleccionadas.isEmpty,
          onSelected: (_) => onSeleccionada(const []),
        ),
        for (final categoria in categorias)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: FilterChip(
              avatar: Icon(iconoCategoria(categoria), size: 16),
              label: Text(etiquetaCategoria(categoria)),
              selected: seleccionadas.contains(categoria),
              onSelected:
                  !seleccionadas.contains(categoria) &&
                      seleccionadas.length >= 3
                  ? null
                  : (activa) => onSeleccionada([
                      for (final previa in seleccionadas)
                        if (previa != categoria) previa,
                      if (activa) categoria,
                    ]),
            ),
          ),
      ],
    ),
  );
}
