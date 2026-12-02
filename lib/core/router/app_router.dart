import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/widgets/app_shell.dart';
import 'package:potro_mapa/features/busqueda/presentation/screens/busqueda_screen.dart';
import 'package:potro_mapa/features/espacio/presentation/screens/espacio_detalle_screen.dart';
import 'package:potro_mapa/features/info/presentation/screens/info_screen.dart';
import 'package:potro_mapa/features/info/presentation/screens/privacidad_screen.dart';
import 'package:potro_mapa/features/mapa/presentation/screens/mapa_screen.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/widgets/capa_selector.dart';

/// Llave global del navegador raíz.
///
/// Permite que las pantallas de detalle y las rutas informativas se muestren
/// por encima del shell, sin la barra de navegación inferior.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
  debugLabel: 'rootNavigator',
);

/// Configuración de rutas nombradas de la aplicación con go_router.
///
/// Estructura:
///  - `/`            : redirige al mapa principal
///  - `/mapa`        : mapa interactivo principal (rama 0)
///  - `/busqueda`    : buscador de espacios (rama 1)
///  - `/info`        : información de la aplicación (rama 2)
///  - `/edificio/:id`: ficha modal de un edificio
///  - `/espacio/:id` : detalle de un espacio (pantalla completa)
///  - `/privacidad`  : política de privacidad (pantalla completa)
class AppRouter {
  AppRouter._();

  static final GoRouter router = crear(navigatorKey: rootNavigatorKey);

  static GoRouter crear({
    GlobalKey<NavigatorState>? navigatorKey,
    String ubicacionInicial = '/',
  }) => GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: ubicacionInicial,
    debugLogDiagnostics: true,
    routes: [
      GoRoute(path: '/', name: 'inicio', redirect: (context, state) => '/mapa'),
      // Ramas principales: comparten la barra de navegación inferior y
      // conservan su estado al cambiar de pestaña.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/mapa',
                name: 'mapa',
                builder: (context, state) => MapaScreen(
                  edificioSolicitado: state.uri.queryParameters['edificio'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/busqueda',
                name: 'busqueda',
                builder: (context, state) => const BusquedaScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/info',
                name: 'info',
                builder: (context, state) => const InfoScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/edificio/:id',
        name: 'edificioDetalle',
        parentNavigatorKey: navigatorKey,
        pageBuilder: (context, state) => _FichaEdificioPage(
          key: state.pageKey,
          id: state.pathParameters['id']!,
        ),
      ),
      // Rutas de pantalla completa sobre el navegador raíz.
      GoRoute(
        path: '/espacio/:id',
        name: 'espacioDetalle',
        parentNavigatorKey: navigatorKey,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          return EspacioDetalleScreen(
            id: id,
            cubiculoId: state.uri.queryParameters['cubiculo'],
          );
        },
      ),
      GoRoute(
        path: '/privacidad',
        name: 'privacidad',
        parentNavigatorKey: navigatorKey,
        builder: (context, state) => const PrivacidadScreen(),
      ),
    ],
    errorBuilder: (context, state) => const _PantallaError(),
  );
}

class _FichaEdificioPage extends Page<void> {
  const _FichaEdificioPage({required super.key, required this.id});

  final String id;

  @override
  Route<void> createRoute(BuildContext context) => ModalBottomSheetRoute<void>(
    settings: this,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : null,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final edificios = ref.watch(edificiosCampusProvider);
        final edificio = edificios.value?.where((e) => e.id == id).firstOrNull;
        if (edificio != null) return CapaSelector(edificio: edificio);
        return SafeArea(
          top: false,
          child: ListTile(
            title: Text(
              edificios.isLoading
                  ? 'Buscando el edificio…'
                  : 'El edificio no está disponible en el catálogo.',
            ),
            trailing: CloseButton(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/mapa');
                }
              },
            ),
          ),
        );
      },
    ),
  );
}

/// Pantalla mostrada cuando no existe una ruta solicitada.
class _PantallaError extends StatelessWidget {
  const _PantallaError();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: moradoUpp.withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.explore_off_outlined,
                    size: 44,
                    color: moradoUpp,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Página no encontrada',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(color: tinta, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'La ruta que buscas no existe o cambió de ubicación dentro '
                  'del Potro Mapa.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: gris, height: 1.4),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: () => context.go('/mapa'),
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Ir al mapa'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
