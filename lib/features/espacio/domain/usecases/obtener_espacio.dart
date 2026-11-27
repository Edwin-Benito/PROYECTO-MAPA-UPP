import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/espacio_repository.dart';

/// Caso de uso para obtener el detalle de un espacio por su identificador.
///
/// Orquesta la llamada al repositorio y representa una acción de negocio
/// desacoplada de la interfaz y de la infraestructura.
class ObtenerEspacio {
  final EspacioRepository _repositorio;

  /// Crea el caso de uso con el [repositorio] de espacios.
  ObtenerEspacio(EspacioRepository repositorio) : _repositorio = repositorio;

  /// Ejecuta la consulta del espacio [espacioId].
  ///
  /// Retorna el detalle del espacio o `null` si no existe. Propaga
  /// [Failure] si ocurre un error de infraestructura.
  Future<EspacioDetalle?> call(String espacioId) async {
    return _repositorio.obtenerEspacio(espacioId);
  }
}
