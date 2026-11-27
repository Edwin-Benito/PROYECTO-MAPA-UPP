import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';

/// Título de sección con una barra de acento morada.
///
/// Se usa para separar bloques de contenido dentro de pantallas informativas.
class SeccionTitulo extends StatelessWidget {
  const SeccionTitulo(this.texto, {this.icono, super.key});

  /// Texto visible del título.
  final String texto;

  /// Icono opcional que acompaña al título.
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: moradoUpp,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        if (icono != null) ...[
          Icon(icono, size: 20, color: doradoUpp),
          const SizedBox(width: 6),
        ],
        Expanded(
          child: Text(
            texto,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: tinta,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}
