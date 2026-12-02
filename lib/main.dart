import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:potro_mapa/core/config/app_config.dart';
import 'package:potro_mapa/core/di/providers.dart';
import 'package:potro_mapa/features/catalogo/presentation/catalogo_providers.dart';
import 'package:potro_mapa/core/tema/tema.dart';

/// Punto de entrada de la aplicación Potro Mapa (Mapa Interactivo UPP).
///
/// Inicializa, en orden:
///  1. Enlace de Flutter (WidgetsFlutterBinding).
///  2. Configuración de variables de entorno (.env) como asset de Flutter.
///    - SUPABASE_URL y SUPABASE_ANON_KEY son obligatorios.
///    - Se eliminó SUPABASE_SECRET_KEY del asset por seguridad.
/// Luego monta el árbol de widgets con Riverpod (ProviderScope) y go_router.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppConfig.init();
  final token = AppConfig.mapboxAccessToken;
  if (token.isNotEmpty) {
    MapboxOptions.setAccessToken(token);
  }

  runApp(const ProviderScope(child: PotroMapaApp()));
}

/// Widget raíz de la aplicación.
///
/// Configura MaterialApp.router con el enrutador go_router provisto por
/// Riverpod y aplica el tema institucional de la UPP.
class PotroMapaApp extends ConsumerStatefulWidget {
  const PotroMapaApp({super.key});

  @override
  ConsumerState<PotroMapaApp> createState() => _PotroMapaAppState();
}

class _PotroMapaAppState extends ConsumerState<PotroMapaApp> {
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _ciclo = AppLifecycleListener(onResume: _actualizar);
    WidgetsBinding.instance.addPostFrameCallback((_) => _actualizar());
  }

  void _actualizar() {
    if (mounted) {
      unawaited(ref.read(estadoCatalogoProvider.notifier).actualizar());
    }
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Potro Mapa - UPP',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      routerConfig: router,
    );
  }
}
