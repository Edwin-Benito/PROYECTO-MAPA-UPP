import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../config/app_config.dart';
import '../red/supabase_client.dart';
import '../router/app_router.dart';

/// Inyección de dependencias global con Riverpod.

/// Proveedor de la configuración de la aplicación (variables de entorno).
/// [AppConfig] es una clase con solo miembros estáticos, no necesita instancia.
final appConfigProvider = Provider((_) => AppConfig);

/// Proveedor del cliente de Supabase (singleton ya inicializado).
final supabaseClientProvider = Provider<SupabaseClient>((ref) => SupabaseClient.instance);

/// Proveedor del enrutador go_router.
final appRouterProvider = Provider<GoRouter>((ref) => AppRouter.router);
