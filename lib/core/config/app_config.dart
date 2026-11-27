import 'package:flutter_dotenv/flutter_dotenv.dart' as env;

/// Configuración de la aplicación leída desde el archivo de entorno (`.env`).
///
/// Expone las variables necesarias por toda la app:
///  - [supabaseUrl]
///  - [supabaseAnonKey]
///  - [mapboxAccessToken]
class AppConfig {
  AppConfig._();

  static String? _supabaseUrl;
  static String? _supabaseAnonKey;
  static String? _mapboxAccessToken;

  /// Carga las variables de entorno desde el asset `config.env` de Flutter.
  static Future<void> init() async {
    await env.dotenv.load(fileName: 'config.env');

    _supabaseUrl = env.dotenv.maybeGet('SUPABASE_URL')?.trim();
    _supabaseAnonKey = env.dotenv.maybeGet('SUPABASE_ANON_KEY')?.trim();
    const tokenCompilacion = String.fromEnvironment('MAPBOX_ACCESS_TOKEN');
    final token = tokenCompilacion.trim().isNotEmpty
        ? tokenCompilacion.trim()
        : env.dotenv.maybeGet('MAPBOX_ACCESS_TOKEN')?.trim() ?? '';
    _mapboxAccessToken = token.startsWith('pk.') ? token : null;

    final url = Uri.tryParse(supabaseUrl);
    if (url == null ||
        !url.hasAuthority ||
        (url.scheme != 'https' && url.scheme != 'http')) {
      throw StateError(
        'SUPABASE_URL no es válida. Revisa la URL en el archivo config.env.',
      );
    }
    if (supabaseAnonKey.isEmpty) {
      throw StateError('Falta SUPABASE_ANON_KEY en el archivo config.env.');
    }
  }

  /// URL del proyecto Supabase.
  static String get supabaseUrl => _supabaseUrl ?? '';

  /// Clave anónima (anon key) pública de Supabase.
  static String get supabaseAnonKey => _supabaseAnonKey ?? '';

  /// Token de acceso de Mapbox para renderizar mapas.
  static String get mapboxAccessToken => _mapboxAccessToken ?? '';

  /// Indica si las variables críticas de Supabase están configuradas.
  static bool get configurado =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
