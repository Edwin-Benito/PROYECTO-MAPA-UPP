import 'package:potro_mapa/core/config/app_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Configuración e inicialización del cliente de Supabase.
///
/// Expone [client] ya inicializado con las
/// variables de entorno cargadas en [AppConfig].
class SupabaseClient {
  SupabaseClient._();

  static SupabaseClient? _instance;

  /// Instancia singleton del wrapper.
  static SupabaseClient get instance => _instance ??= SupabaseClient._();

  /// Inicializa el cliente de Supabase usando [AppConfig.supabaseUrl] y
  /// [AppConfig.supabaseAnonKey]. Debe llamarse antes de usar [client].
  static Future<void> init() async {
    await sb.Supabase.initialize(
      url: AppConfig.supabaseUrl,
      publishableKey: AppConfig.supabaseAnonKey,
    );
  }

  Future<void>? _conexion;

  Future<sb.SupabaseClient> conectar() async {
    try {
      await (_conexion ??= init());
      return client;
    } catch (_) {
      _conexion = null;
      rethrow;
    }
  }

  /// Cliente de Supabase listo para usar.
  sb.SupabaseClient get client => sb.Supabase.instance.client;

  /// Usuario autenticado actualmente, si existe.
  sb.User? get currentUser => sb.Supabase.instance.client.auth.currentUser;

  /// Indica si hay una sesión activa.
  bool get isAuthenticated => currentUser != null;
}
