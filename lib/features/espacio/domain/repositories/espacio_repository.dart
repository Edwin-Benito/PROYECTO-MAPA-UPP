import 'package:potro_mapa/core/errores/failure.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';

/// Contrato de acceso a datos de espacios.
///
/// Las implementaciones pueden consultar Supabase, un mock para pruebas o
/// una caché local sin que el resto de la app lo sepa.
abstract class EspacioRepository {
  /// Obtiene el detalle de un espacio por su [espacioId].
  ///
  /// Retorna `null` si no existe el espacio. Lanza una [Failure] en caso de
  /// error de infraestructura (red, servidor, etc.).
  Future<EspacioDetalle?> obtenerEspacio(String espacioId);
}
