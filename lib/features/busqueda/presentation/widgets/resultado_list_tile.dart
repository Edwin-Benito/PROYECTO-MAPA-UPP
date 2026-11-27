import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/utils/etiquetas.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';

/// Fila de la lista de resultados de búsqueda.
///
/// Muestra el icono y color de la categoría, el nombre del espacio, su
/// edificio y nivel, y una etiqueta con el tipo de espacio.
class ResultadoListTile extends StatelessWidget {
  final ResultadoBusqueda resultado;
  final VoidCallback onTap;

  const ResultadoListTile({
    super.key,
    required this.resultado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final categoria = resultado.categoria;
    final color = colorCategoria(categoria);
    final tipo = resultado.tipo.trim().isEmpty
        ? etiquetaCategoria(categoria)
        : resultado.tipo;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      elevation: 0,
      color: superficie,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: borde),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(iconoCategoria(categoria), color: color, size: 24),
        ),
        title: Text(
          resultado.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: tinta,
            fontSize: 15,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 15, color: gris),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  resultado.edificio,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: gris, fontSize: 12.5),
                ),
              ),
              if (resultado.piso != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: doradoUpp.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    etiquetaNivel(resultado.piso),
                    style: const TextStyle(
                      color: doradoUpp,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                tipo,
                style: TextStyle(
                  color: color,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Icon(Icons.chevron_right, color: gris, size: 20),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
