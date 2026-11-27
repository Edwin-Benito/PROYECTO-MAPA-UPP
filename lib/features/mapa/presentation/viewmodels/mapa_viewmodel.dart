import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import 'package:potro_mapa/core/red/supabase_client.dart';
import 'package:potro_mapa/features/mapa/data/datasources/supabase_catalogo_datasource.dart';
import 'package:potro_mapa/features/mapa/data/datasources/supabase_navegacion_datasource.dart';
import 'package:potro_mapa/features/mapa/data/repositories/catalogo_repository_impl.dart';
import 'package:potro_mapa/features/mapa/data/repositories/navegacion_repository_impl.dart';
import 'package:potro_mapa/features/mapa/domain/entities/arista_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/entities/nodo_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/domain/entities/plano.dart';
import 'package:potro_mapa/features/mapa/domain/usecases/obtener_aristas_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/usecases/obtener_edificios.dart';
import 'package:potro_mapa/features/mapa/domain/usecases/obtener_nodos_navegacion.dart';
import 'package:potro_mapa/features/mapa/domain/usecases/obtener_pisos.dart';
import 'package:potro_mapa/features/mapa/domain/usecases/obtener_plano.dart';

// ============================================================================
// Providers de inyección de dependencias de la feature mapa
// ============================================================================

/// DataSource de Supabase para el catálogo.
final supabaseCatalogoDataSourceProvider =
    Provider<SupabaseCatalogoDataSource>((ref) {
  return SupabaseCatalogoDataSource(SupabaseClient.instance.client);
});

/// DataSource de Supabase para navegación.
final supabaseNavegacionDataSourceProvider =
    Provider<SupabaseNavegacionDataSource>((ref) {
  return SupabaseNavegacionDataSource(SupabaseClient.instance.client);
});

/// Repositorio de catálogo (implementación concreta).
final catalogoRepositoryProvider = Provider<CatalogoRepositoryImpl>((ref) {
  final dataSource = ref.watch(supabaseCatalogoDataSourceProvider);
  return CatalogoRepositoryImpl(dataSource);
});

/// Repositorio de navegación (implementación concreta).
final navegacionRepositoryProvider = Provider<NavegacionRepositoryImpl>((ref) {
  final dataSource = ref.watch(supabaseNavegacionDataSourceProvider);
  return NavegacionRepositoryImpl(dataSource);
});

/// Use case: obtener edificios.
final obtenerEdificiosUseCaseProvider = Provider<ObtenerEdificios>((ref) {
  return ObtenerEdificios(ref.read(catalogoRepositoryProvider));
});

/// Use case: obtener pisos por edificio.
final obtenerPisosUseCaseProvider = Provider<ObtenerPisos>((ref) {
  return ObtenerPisos(ref.read(catalogoRepositoryProvider));
});

/// Use case: obtener plano por piso.
final obtenerPlanoUseCaseProvider = Provider<ObtenerPlano>((ref) {
  return ObtenerPlano(ref.read(catalogoRepositoryProvider));
});

/// Use case: obtener nodos de navegación.
final obtenerNodosNavegacionUseCaseProvider =
    Provider<ObtenerNodosNavegacion>((ref) {
  return ObtenerNodosNavegacion(ref.read(navegacionRepositoryProvider));
});

/// Use case: obtener aristas de navegación.
final obtenerAristasNavegacionUseCaseProvider =
    Provider<ObtenerAristasNavegacion>((ref) {
  return ObtenerAristasNavegacion(ref.read(navegacionRepositoryProvider));
});

/// ViewModel del mapa. Expone la lista de edificios como `AsyncValue` y
/// métodos para seleccionar edificio, cargar pisos, cargar el plano y
/// calcular rutas entre edificios.
final mapaViewModelProvider =
    AsyncNotifierProvider<MapaViewModel, List<Edificio>>(
  MapaViewModel.new,
);

/// ViewModel de la pantalla del mapa.
///
/// Extiende [Notifier] con estado [AsyncValue] de [List<Edificio>] y mantiene
/// en memoria el edificio seleccionado, sus pisos, el plano activo y los datos
/// de navegación (nodos, aristas y ruta calculada).
class MapaViewModel extends AsyncNotifier<List<Edificio>> {
  ObtenerEdificios get _obtenerEdificios =>
      ref.read(obtenerEdificiosUseCaseProvider);
  ObtenerPisos get _obtenerPisos => ref.read(obtenerPisosUseCaseProvider);
  ObtenerPlano get _obtenerPlano => ref.read(obtenerPlanoUseCaseProvider);
  ObtenerNodosNavegacion get _obtenerNodosNavegacion =>
      ref.read(obtenerNodosNavegacionUseCaseProvider);
  ObtenerAristasNavegacion get _obtenerAristasNavegacion =>
      ref.read(obtenerAristasNavegacionUseCaseProvider);
  /// Caché de la última lista de edificios cargada.
  List<Edificio> _edificiosCache = [];

  Edificio? _edificioSeleccionado;
  List<Piso> _pisos = [];
  Plano? _plano;

  /// Datos de navegación en memoria.
  List<NodoNavegacion> _nodos = [];
  List<AristaNavegacion> _aristas = [];
  Map<String, NodoNavegacion> _nodosPorId = {};

  /// Ruta calculada: lista de nodos desde el origen hasta el destino.
  List<NodoNavegacion> _ruta = [];
  NodoNavegacion? _nodoOrigen;
  NodoNavegacion? _nodoDestino;

  /// Edificio seleccionado como origen de la ruta.
  Edificio? _edificioOrigenRuta;

  /// Edificio seleccionado como destino de la ruta.
  Edificio? _edificioDestinoRuta;

  /// Distancia de la ruta calculada (texto formateado).
  String? _distanciaRuta;

  /// Tiempo estimado de la ruta calculada (texto formateado).
  String? _tiempoRuta;

  /// Error de la ruta (si hubo fallo al calcular).
  String? _errorRuta;

  /// Edificio actualmente seleccionado, o `null`.
  Edificio? get edificioSeleccionado => _edificioSeleccionado;

  /// Pisos del edificio seleccionado.
  List<Piso> get pisos => _pisos;

  /// Plano del piso seleccionado, o `null`.
  Plano? get plano => _plano;

  /// Nodos de navegación cargados.
  List<NodoNavegacion> get nodos => _nodos;

  /// Aristas de navegación cargadas.
  List<AristaNavegacion> get aristas => _aristas;

  /// Ruta calculada actual (lista de nodos).
  List<NodoNavegacion> get ruta => _ruta;

  /// Nodo de origen de la ruta actual.
  NodoNavegacion? get nodoOrigen => _nodoOrigen;

  /// Nodo de destino de la ruta actual.
  NodoNavegacion? get nodoDestino => _nodoDestino;

  /// Indica si hay una ruta calculada.
  bool get tieneRuta => _ruta.isNotEmpty;

  /// Edificio origen seleccionado para la ruta.
  Edificio? get edificioOrigenRuta => _edificioOrigenRuta;

  /// Edificio destino seleccionado para la ruta.
  Edificio? get edificioDestinoRuta => _edificioDestinoRuta;

  /// Distancia de la ruta (texto).
  String? get distanciaRuta => _distanciaRuta;

  /// Tiempo estimado de la ruta (texto).
  String? get tiempoRuta => _tiempoRuta;

  /// Error de la ruta (si hubo fallo).
  String? get errorRuta => _errorRuta;

  /// Indica si se puede calcular la ruta (ambos edificios seleccionados y distintos).
  bool get puedeCalcularRuta =>
      _edificioOrigenRuta != null &&
      _edificioDestinoRuta != null &&
      _edificioOrigenRuta!.id != _edificioDestinoRuta!.id;

  @override
  Future<List<Edificio>> build() async {
    final edificios = await _obtenerEdificios();
    _edificiosCache = edificios;
    await _cargarNavegacion();
    return edificios;
  }

  /// Carga los nodos y aristas de navegación desde Supabase.
  Future<void> _cargarNavegacion() async {
    final nodosResult = await AsyncValue.guard(() => _obtenerNodosNavegacion());
    final aristasResult =
        await AsyncValue.guard(() => _obtenerAristasNavegacion());

    _nodos = nodosResult.value ?? [];
    _aristas = aristasResult.value ?? [];
    _nodosPorId = {for (final n in _nodos) n.id: n};
  }

  /// Carga la lista de edificios del catálogo.
  Future<void> cargarEdificios() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _obtenerEdificios());
    if (state.value != null) {
      _edificiosCache = state.value!;
    }
    await _cargarNavegacion();
  }

  /// Selecciona un edificio y carga sus pisos.
  Future<void> seleccionarEdificio(Edificio edificio) async {
    _edificioSeleccionado = edificio;
    _plano = null;
    await cargarPisos(edificio.id);
  }

  /// Carga los pisos de un edificio y notifica a los oyentes.
  Future<void> cargarPisos(String edificioId) async {
    final result = await AsyncValue.guard(() => _obtenerPisos(edificioId));
    _pisos = result.value ?? [];
    _notificarCambioSecundario();
  }

  /// Carga el plano de un piso y notifica a los oyentes.
  Future<void> cargarPlano(String pisoId) async {
    final result = await AsyncValue.guard(() => _obtenerPlano(pisoId));
    _plano = result.value;
    _notificarCambioSecundario();
  }

  /// Limpia la selección actual (edificio, pisos y plano).
  void limpiarSeleccion() {
    _edificioSeleccionado = null;
    _pisos = [];
    _plano = null;
    _notificarCambioSecundario();
  }

  /// Vuelve a emitir el estado actual de edificios para forzar la
  /// reconstrucción de la UI cuando cambian datos secundarios (pisos/plano).
  void _notificarCambioSecundario() {
    final edificios = _edificiosCache.isNotEmpty
        ? _edificiosCache
        : (state.value ?? const <Edificio>[]);
    state = AsyncValue.data(edificios.toList(growable: false));
  }

  // ============================================================================
  // Navegación: cálculo de ruta entre edificios
  // ============================================================================

  /// Obtiene los edificios que pueden ser origen o destino de una ruta
  /// (tienen nodo de acceso al perímetro).
  List<Edificio> get edificiosParaRuta {
    return _edificiosCache.where((e) => e.esNodoRuta).toList(growable: false);
  }

  /// Selecciona el edificio origen de la ruta.
  void seleccionarEdificioOrigenRuta(Edificio edificio) {
    _edificioOrigenRuta = edificio;
    _errorRuta = null;
    _distanciaRuta = null;
    _tiempoRuta = null;
    limpiarRuta();
    _notificarCambioSecundario();
  }

  /// Selecciona el edificio destino de la ruta.
  void seleccionarEdificioDestinoRuta(Edificio edificio) {
    _edificioDestinoRuta = edificio;
    _errorRuta = null;
    _distanciaRuta = null;
    _tiempoRuta = null;
    limpiarRuta();
    _notificarCambioSecundario();
  }

  /// Calcula la ruta más corta entre los edificios seleccionados usando Dijkstra.
  ///
  /// Lanza [StateError] si no se encuentra ruta.
  Future<void> calcularRutaEntreEdificios() async {
    if (_edificioOrigenRuta == null || _edificioDestinoRuta == null) return;
    if (_edificioOrigenRuta!.id == _edificioDestinoRuta!.id) {
      _ruta = [];
      _nodoOrigen = null;
      _nodoDestino = null;
      _distanciaRuta = null;
      _tiempoRuta = null;
      _errorRuta = 'El origen y el destino deben ser distintos.';
      _notificarCambioSecundario();
      return;
    }

    final nodosOrigen = _nodos
        .where((n) =>
            n.edificioId == _edificioOrigenRuta!.id && n.tipoNodo == 'acceso')
        .toList(growable: false);
    final nodosDestino = _nodos
        .where((n) =>
            n.edificioId == _edificioDestinoRuta!.id && n.tipoNodo == 'acceso')
        .toList(growable: false);
    if (nodosOrigen.isEmpty || nodosDestino.isEmpty) {
      _ruta = [];
      _nodoOrigen = null;
      _nodoDestino = null;
      _distanciaRuta = null;
      _tiempoRuta = null;
      _errorRuta = 'Uno de los edificios no tiene un acceso registrado.';
      _notificarCambioSecundario();
      return;
    }

    final nodoOrigen = nodosOrigen.first;
    final nodoDestino = nodosDestino.first;

    // Construir grafo de adyacencia desde aristas
    final adyacencia = <String, List<MapEntry<String, double>>>{};
    for (final arista in _aristas) {
      if (!arista.accesible || arista.escaleras) continue;
      adyacencia
          .putIfAbsent(arista.nodoOrigen, () => [])
          .add(MapEntry(arista.nodoDestino, arista.distanciaMetros));
      adyacencia
          .putIfAbsent(arista.nodoDestino, () => [])
          .add(MapEntry(arista.nodoOrigen, arista.distanciaMetros));
    }

    // Dijkstra
    final distancias = <String, double>{};
    final previos = <String, String>{};
    final visitados = <String>{};

    for (final nodo in _nodos) {
      distancias[nodo.id] = double.infinity;
    }
    distancias[nodoOrigen.id] = 0;

    final pendiente = <String, double>{nodoOrigen.id: 0};

    while (pendiente.isNotEmpty) {
      // Tomar el nodo con menor distancia
      String actual =
          pendiente.entries.reduce((a, b) => a.value < b.value ? a : b).key;
      pendiente.remove(actual);

      if (visitados.contains(actual)) continue;
      visitados.add(actual);

      if (actual == nodoDestino.id) break;

      for (final entrada in adyacencia[actual] ?? const []) {
        final vecino = entrada.key;
        final peso = entrada.value;
        if (visitados.contains(vecino)) continue;

        final nuevaDistancia = distancias[actual]! + peso;
        if (nuevaDistancia < (distancias[vecino] ?? double.infinity)) {
          distancias[vecino] = nuevaDistancia;
          previos[vecino] = actual;
          pendiente[vecino] = nuevaDistancia;
        }
      }
    }

    // Reconstruir camino
    if (distancias[nodoDestino.id] == double.infinity) {
      _errorRuta =
          'No se encontró ruta entre ${_edificioOrigenRuta!.nombre} y ${_edificioDestinoRuta!.nombre}';
      _distanciaRuta = null;
      _tiempoRuta = null;
      _ruta = [];
      _nodoOrigen = null;
      _nodoDestino = null;
      _notificarCambioSecundario();
      return;
    }

    List<String> camino = <String>[];
    String? actual = nodoDestino.id;
    while (actual != null) {
      camino.add(actual);
      actual = previos[actual];
    }
    camino = camino.reversed.toList();

    _ruta = camino.map((id) => _nodosPorId[id]!).toList(growable: false);
    _nodoOrigen = nodoOrigen;
    _nodoDestino = nodoDestino;
    _errorRuta = null;

    // Calcular distancia total y tiempo desde las aristas.
    double distanciaTotal = 0;
    int tiempoTotal = 0;
    final nodosRuta = _ruta;
    for (int i = 0; i < nodosRuta.length - 1; i++) {
      final origen = nodosRuta[i];
      final destino = nodosRuta[i + 1];
      final arista = _aristas.firstWhere(
        (a) =>
            (a.nodoOrigen == origen.id && a.nodoDestino == destino.id) ||
            (a.nodoOrigen == destino.id && a.nodoDestino == origen.id),
      );
      distanciaTotal += arista.distanciaMetros;
      tiempoTotal += arista.tiempoCaminoSegundos;
    }

    _distanciaRuta = '${distanciaTotal.toStringAsFixed(1)} m';
    final minutos = (tiempoTotal / 60).ceil();
    _tiempoRuta = minutos == 1 ? '1 min' : '$minutos min';
    _notificarCambioSecundario();
  }

  /// Limpia la ruta calculada.
  void limpiarRuta() {
    _ruta = [];
    _nodoOrigen = null;
    _nodoDestino = null;
  }

  /// Devuelve las coordenadas [LatLng] de la ruta actual para dibujar en el mapa.
  List<LatLng> get rutaCoordenadas {
    return _ruta.map((n) => n.latLng).toList(growable: false);
  }
}
