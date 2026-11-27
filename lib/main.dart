import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:potro_mapa/core/config/app_config.dart';
import 'package:potro_mapa/core/di/providers.dart';
import 'package:potro_mapa/core/red/supabase_client.dart';
import 'package:potro_mapa/core/tema/tema.dart';

/// Punto de entrada de la aplicación Potro Mapa (Mapa Interactivo UPP).
///
/// Inicializa, en orden:
///  1. Enlace de Flutter (WidgetsFlutterBinding).
///  2. Configuración de variables de entorno (.env) como asset de Flutter.
///    - SUPABASE_URL y SUPABASE_ANON_KEY son obligatorios.
///    - MAPBOX_ACCESS_TOKEN se configura para flutter_map (tiles de Mapbox).
///    - Se eliminó SUPABASE_SECRET_KEY del asset por seguridad.
///  3. Cliente de Supabase.
/// Luego monta el árbol de widgets con Riverpod (ProviderScope) y go_router.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AppConfig.init();
  await SupabaseClient.init();

  runApp(const ProviderScope(child: PotroMapaApp()));
}

/// Widget raíz de la aplicación.
///
/// Configura MaterialApp.router con el enrutador go_router provisto por
/// Riverpod y aplica el tema institucional de la UPP.
/// El mapa usa flutter_map con tiles de Mapbox (token desde config.env).
class PotroMapaApp extends ConsumerWidget {
  const PotroMapaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'Potro Mapa - UPP',
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      routerConfig: router,
    );
  }
}