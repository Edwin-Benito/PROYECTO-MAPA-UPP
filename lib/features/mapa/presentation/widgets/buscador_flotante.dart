import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:potro_mapa/core/tema/tema.dart';

/// Botón flotante que lleva a la pantalla de búsqueda de espacios.
///
/// Cambia de rama con `go` (no `push`) para que la barra de navegación
/// inferior refleje correctamente la pestaña activa.
class BuscadorFlotante extends StatelessWidget {
  const BuscadorFlotante({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'buscar_espacios_fab',
      backgroundColor: moradoUpp,
      foregroundColor: fondo,
      elevation: 4,
      onPressed: () => context.go('/busqueda'),
      icon: const Icon(Icons.search),
      label: const Text(
        'Buscar',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
