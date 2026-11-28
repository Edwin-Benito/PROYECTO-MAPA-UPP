import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Botón flotante que lleva a la pantalla de búsqueda de espacios.
///
/// Cambia de rama con `go` (no `push`) para que la barra de navegación
/// inferior refleje correctamente la pestaña activa.
class BuscadorFlotante extends StatelessWidget {
  const BuscadorFlotante({super.key});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: () => context.go('/busqueda'),
      icon: const Icon(Icons.search),
      label: const Text(
        'Buscar',
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
    );
  }
}
