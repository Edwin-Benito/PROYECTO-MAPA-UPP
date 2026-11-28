import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:potro_mapa/core/tema/tema.dart';

/// Contenedor visual de las ramas principales de la aplicación.
///
/// Muestra el contenido de la rama activa ([navigationShell]) y una barra de
/// navegación inferior Material 3 con tres destinos: Mapa, Buscar e Info.
/// Las ramas conservan su estado gracias a `StatefulShellRoute.indexedStack`.
class AppShell extends StatelessWidget {
  const AppShell({required this.navigationShell, super.key});

  /// Estado de navegación de las ramas del shell.
  final StatefulNavigationShell navigationShell;

  /// Cambia a la rama indicada.
  ///
  /// Si el usuario vuelve a tocar la rama activa, se regresa a su ubicación
  /// inicial (por ejemplo, la raíz del mapa o del buscador).
  void _seleccionarRama(int indice) {
    navigationShell.goBranch(
      indice,
      initialLocation: indice == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tecladoEnMapa =
        navigationShell.currentIndex == 0 &&
        MediaQuery.viewInsetsOf(context).bottom > 0;
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: tecladoEnMapa
          ? null
          : DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: borde)),
              ),
              child: NavigationBarTheme(
                data: NavigationBarThemeData(
                  // Iconos y etiquetas: morado cuando el destino está activo.
                  iconTheme: WidgetStateProperty.resolveWith((estados) {
                    final seleccionado = estados.contains(WidgetState.selected);
                    return IconThemeData(
                      color: seleccionado ? moradoUpp : gris,
                      size: 24,
                    );
                  }),
                  labelTextStyle: WidgetStateProperty.resolveWith((estados) {
                    final seleccionado = estados.contains(WidgetState.selected);
                    return TextStyle(
                      fontSize: 12,
                      fontWeight: seleccionado
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: seleccionado ? moradoUpp : gris,
                    );
                  }),
                ),
                child: NavigationBar(
                  selectedIndex: navigationShell.currentIndex,
                  onDestinationSelected: _seleccionarRama,
                  backgroundColor: superficie,
                  surfaceTintColor: Colors.transparent,
                  indicatorColor: doradoUpp.withValues(alpha: 0.18),
                  elevation: 0,
                  height: 72,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  destinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.map_outlined),
                      selectedIcon: Icon(Icons.map),
                      label: 'Mapa',
                      tooltip: 'Mapa del campus',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.search),
                      selectedIcon: Icon(Icons.search),
                      label: 'Buscar',
                      tooltip: 'Buscar espacios',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.info_outline),
                      selectedIcon: Icon(Icons.info),
                      label: 'Info',
                      tooltip: 'Información de la aplicación',
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
