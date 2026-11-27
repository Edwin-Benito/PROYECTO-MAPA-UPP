import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/domain/entities/plano.dart';

/// Contrato del repositorio de catálogo de la feature mapa.
///
/// Define las operaciones de consulta de edificios, pisos y planos sin
/// exponer detalles de la infraestructura (Supabase, REST, etc.).
abstract class CatalogoRepository {
  /// Obtiene la lista de edificios activos del catálogo.
  Future<List<Edificio>> obtenerEdificios();

  /// Obtiene los pisos de un edificio determinado.
  Future<List<Piso>> obtenerPisosPorEdificio(String edificioId);

  /// Obtiene el plano publicado de un piso, si existe.
  Future<Plano?> obtenerPlanoPorPiso(String pisoId);
}
