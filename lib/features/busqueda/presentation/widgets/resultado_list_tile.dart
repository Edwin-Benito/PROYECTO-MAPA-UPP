import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/tema/tema.dart';
import '../../../../core/utils/etiquetas.dart';
import '../../domain/entities/resultado_busqueda.dart';
import '../../../mapa/presentation/widgets/preparar_destino.dart';

class ResultadoListTile extends StatelessWidget {
  const ResultadoListTile({super.key, required this.resultado});

  final ResultadoBusqueda resultado;

  @override
  Widget build(BuildContext context) {
    final edificioId = resultado.edificioId;
    final esEdificio = resultado.categoria == 'edificio';
    final espacioId = esEdificio
        ? null
        : resultado.espacioPadreId ?? resultado.id;
    final uri = esEdificio
        ? Uri(path: '/mapa', queryParameters: {'edificio': resultado.id})
        : Uri(
            path: '/espacio/$espacioId',
            queryParameters: resultado.espacioPadreId == null
                ? null
                : {'cubiculo': resultado.id},
          );
    final color = colorCategoria(resultado.categoria);
    final contexto = [
      if (resultado.edificio.isNotEmpty) resultado.edificio,
      if (resultado.pisoNombre case final nombre? when nombre.isNotEmpty)
        nombre
      else if (resultado.piso != null)
        etiquetaNivel(resultado.piso),
      if (resultado.tipo.isNotEmpty) resultado.tipo,
    ].join(' · ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      elevation: 0,
      color: superficie,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          foregroundColor: color == doradoUpp ? tinta : color,
          child: Icon(iconoCategoria(resultado.categoria)),
        ),
        title: Text(
          resultado.nombre,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: contexto.isEmpty ? null : Text(contexto),
        trailing: edificioId == null
            ? const Icon(Icons.chevron_right)
            : IconButton(
                tooltip: 'Cómo llegar a ${resultado.nombre}',
                icon: const Icon(Icons.directions_walk),
                onPressed: () => mostrarPreparacionRuta(context, (
                  edificioId: edificioId,
                  nombre: esEdificio || resultado.edificio.isEmpty
                      ? resultado.nombre
                      : '${resultado.nombre} · ${resultado.edificio}',
                  espacioId: espacioId,
                  piso: resultado.pisoNombre,
                  indicaciones: null,
                )),
              ),
        onTap: () {
          FocusScope.of(context).unfocus();
          if (esEdificio) {
            context.go(uri.toString());
          } else {
            context.push(uri.toString());
          }
        },
      ),
    );
  }
}
