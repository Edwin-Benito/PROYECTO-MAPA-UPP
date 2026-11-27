import 'package:potro_mapa/features/busqueda/domain/entities/tipo_espacio.dart';
import 'package:potro_mapa/features/busqueda/domain/repositories/busqueda_repository.dart';

/// Caso de uso: obtener sugerencias de tipos de espacio.
///
/// Delegada al [BusquedaRepository], devuelve la lista de tipos de espacio
/// disponibles para mostrar como sugerencias o filtros.
class ObtenerSugerencias {
  final BusquedaRepository repository;

  ObtenerSugerencias(this.repository);

  /// Ejecuta la obtención de tipos de espacio.
  Future<List<TipoEspacio>> call() => repository.obtenerTiposEspacio();
}