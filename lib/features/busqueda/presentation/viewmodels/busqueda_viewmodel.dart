import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:potro_mapa/core/di/providers.dart';
import 'package:potro_mapa/features/busqueda/data/datasources/supabase_busqueda_datasource.dart';
import 'package:potro_mapa/features/busqueda/data/repositories/busqueda_repository_impl.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/domain/repositories/busqueda_repository.dart';
import 'package:potro_mapa/features/busqueda/domain/usecases/buscar_global.dart';
import 'package:potro_mapa/features/busqueda/domain/usecases/obtener_sugerencias.dart';

/// Cantidad máxima de sugerencias que se muestran al abrir la pantalla.
const int kLimiteSugerencias = 30;

/// Cantidad máxima de resultados para una búsqueda con término o filtros.
const int kLimiteResultados = 50;

/// Proveedor del datasource de búsqueda de Supabase.
final supabaseBusquedaDataSourceProvider = Provider<SupabaseBusquedaDataSource>(
  (ref) {
    final client = ref.watch(supabaseClientProvider);
    return SupabaseBusquedaDataSource(client);
  },
);

/// Proveedor del repositorio de búsqueda.
final busquedaRepositoryProvider = Provider<BusquedaRepository>((ref) {
  final dataSource = ref.watch(supabaseBusquedaDataSourceProvider);
  return BusquedaRepositoryImpl(dataSource);
});

/// Proveedor del caso de uso BuscarGlobal.
final buscarGlobalProvider = Provider<BuscarGlobal>((ref) {
  final repository = ref.watch(busquedaRepositoryProvider);
  return BuscarGlobal(repository);
});

/// Proveedor del caso de uso ObtenerSugerencias.
final obtenerSugerenciasProvider = Provider<ObtenerSugerencias>((ref) {
  final repository = ref.watch(busquedaRepositoryProvider);
  return ObtenerSugerencias(repository);
});

/// ViewModel de la pantalla de búsqueda.
///
/// Mantiene el término de texto y el conjunto de categorías seleccionadas, y
/// expone los resultados como [AsyncValue]. Cada cambio (término o filtros)
/// se resuelve en una sola consulta que combina ambos criterios, de modo que
/// los chips nunca pierden la búsqueda escrita.
///
/// `build()` carga las primeras sugerencias para que la pantalla nunca
/// arranque vacía.
class BusquedaViewModel extends Notifier<AsyncValue<List<ResultadoBusqueda>>> {
  String _termino = '';
  final Set<String> _categorias = <String>{};

  /// Identificador de la última consulta lanzada. Sirve para descartar
  /// respuestas que llegan tarde (por ejemplo, al escribir rápido).
  int _solicitud = 0;

  /// Término de búsqueda vigente (sin espacios sobrantes).
  String get termino => _termino;

  /// Categorías seleccionadas actualmente.
  Set<String> get categorias => Set<String>.unmodifiable(_categorias);

  /// Indica si hay al menos un filtro de categoría activo.
  bool get hayFiltros => _categorias.isNotEmpty;

  @override
  AsyncValue<List<ResultadoBusqueda>> build() {
    Future.microtask(() {
      if (ref.mounted && _solicitud == 0) return _ejecutar();
    });
    return const AsyncValue.loading();
  }

  /// Ejecuta la búsqueda para [termino] conservando los filtros activos.
  Future<void> buscar(String termino) async {
    _termino = termino.trim();
    await _ejecutar();
  }

  /// Activa o desactiva una [categoria] y vuelve a consultar combinando el
  /// término de búsqueda vigente con la nueva selección.
  Future<void> alternarCategoria(String categoria) async {
    final normalizada = categoria.trim().toLowerCase();
    if (normalizada.isEmpty) return;

    if (!_categorias.remove(normalizada)) {
      _categorias.add(normalizada);
    }
    await _ejecutar();
  }

  /// Reemplaza la selección de categorías por [seleccionadas] y consulta.
  Future<void> establecerCategorias(Iterable<String> seleccionadas) async {
    final nuevas = seleccionadas
        .map((categoria) => categoria.trim().toLowerCase())
        .where((categoria) => categoria.isNotEmpty)
        .toSet();

    final sinCambios =
        nuevas.length == _categorias.length && nuevas.containsAll(_categorias);
    if (sinCambios) return;

    _categorias
      ..clear()
      ..addAll(nuevas);
    await _ejecutar();
  }

  /// Quita todos los filtros de categoría y consulta de nuevo.
  Future<void> limpiarCategorias() async {
    if (_categorias.isEmpty) return;
    _categorias.clear();
    await _ejecutar();
  }

  /// Restablece término y filtros, y vuelve a mostrar las sugerencias.
  Future<void> limpiar() async {
    final yaLimpio = _termino.isEmpty && _categorias.isEmpty;
    _termino = '';
    _categorias.clear();
    if (yaLimpio && state.hasValue) return;
    await _ejecutar();
  }

  /// Repite la última consulta mostrando el indicador de carga completo.
  Future<void> recargar() async {
    await _ejecutar();
  }

  /// Consulta al repositorio combinando término + categorías.
  Future<List<ResultadoBusqueda>> _consultar({required int limite}) {
    return ref.read(buscarGlobalProvider)(
      _termino,
      categorias: _categorias.toList(growable: false),
      limite: limite,
    );
  }

  /// Lanza la consulta actual y actualiza el estado, ignorando respuestas
  /// obsoletas si mientras tanto se disparó otra búsqueda.
  Future<void> _ejecutar() async {
    final solicitud = ++_solicitud;
    final limite = (_termino.isEmpty && _categorias.isEmpty)
        ? kLimiteSugerencias
        : kLimiteResultados;

    state = const AsyncValue.loading();

    try {
      final resultados = await _consultar(limite: limite);
      if (!ref.mounted || solicitud != _solicitud) return;
      state = AsyncValue.data(resultados);
    } catch (error, stackTrace) {
      if (!ref.mounted || solicitud != _solicitud) return;
      state = AsyncValue.error(error, stackTrace);
    }
  }
}

/// Proveedor del ViewModel de búsqueda.
final busquedaViewModelProvider =
    NotifierProvider<BusquedaViewModel, AsyncValue<List<ResultadoBusqueda>>>(
      BusquedaViewModel.new,
    );

/// Carga de espacios por piso o búsqueda acotada a un edificio.
final espaciosCatalogoProvider = FutureProvider.autoDispose
    .family<
      List<ResultadoBusqueda>,
      ({
        String? edificioId,
        String? pisoId,
        String termino,
        int limite,
        int desplazamiento,
      })
    >(
      (ref, criterios) => ref
          .watch(busquedaRepositoryProvider)
          .buscarEspacios(
            criterios.termino,
            edificioId: criterios.edificioId,
            pisoId: criterios.pisoId,
            limite: criterios.limite,
            desplazamiento: criterios.desplazamiento,
          ),
    );
