import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/routing/accesos_ruta.dart';
import '../../data/routing/routing_providers.dart';
import '../../data/routing/valhalla_codec.dart' show validarPuntosRuta;
import '../../data/ubicacion/ubicacion_movil.dart';
import '../../domain/repositories/routing_service.dart';
import 'mapa_viewmodel.dart';

final rutaViewModelProvider = NotifierProvider<RutaViewModel, EstadoRuta>(
  RutaViewModel.new,
);

enum FaseMotorLocal { pendiente, inicializando, disponible, noDisponible }

class EstadoRuta {
  const EstadoRuta({
    this.activo = false,
    this.origenCatalogo,
    this.origenGps = false,
    this.destino,
    this.ruta = const AsyncData(null),
    this.motorLocal = FaseMotorLocal.pendiente,
    this.paso,
  });

  final bool activo;
  final DestinoCatalogo? origenCatalogo;
  final bool origenGps;
  final DestinoCatalogo? destino;
  final AsyncValue<ResultadoRuta?> ruta;
  final FaseMotorLocal motorLocal;
  final int? paso;

  bool get mismoEdificio =>
      origenCatalogo != null &&
      origenCatalogo!.edificioId == destino?.edificioId;

  double? get distanciaRestante {
    final resultado = ruta.value;
    if (resultado == null || paso == null) return null;
    if (paso == resultado.instrucciones.length - 1) return 0;
    final recorrida = resultado.instrucciones
        .take(paso!)
        .fold(
          0.0,
          (metros, instruccion) => metros + instruccion.distanciaMetros,
        );
    return (resultado.distanciaMetros - recorrida).clamp(
      0,
      resultado.distanciaMetros,
    );
  }
}

class RutaViewModel extends Notifier<EstadoRuta> {
  int _solicitud = 0;

  @override
  EstadoRuta build() => const EstadoRuta();

  void abrir([DestinoCatalogo? destino]) {
    if (state.activo && destino == null) return;
    _solicitud++;
    state = EstadoRuta(
      activo: true,
      origenCatalogo: state.origenCatalogo,
      origenGps: state.origenGps,
      destino: destino,
    );
  }

  void elegirOrigen(DestinoCatalogo seleccion) {
    _solicitud++;
    state = EstadoRuta(
      activo: true,
      origenCatalogo: seleccion,
      destino: state.destino,
    );
  }

  void elegirDestino(DestinoCatalogo destino) => abrir(destino);

  void intercambiar() {
    final origen = state.origenCatalogo;
    final destino = state.destino;
    if (origen == null || destino == null) return;
    _solicitud++;
    state = EstadoRuta(activo: true, origenCatalogo: destino, destino: origen);
  }

  Future<void> usarGps() async {
    _solicitud++;
    state = EstadoRuta(activo: true, destino: state.destino, origenGps: true);
    await ref.read(posicionActualProvider.notifier).obtener();
  }

  bool _vigente(int solicitud) => ref.mounted && solicitud == _solicitud;

  Future<void> calcular() async {
    if (!state.activo ||
        state.paso != null ||
        state.ruta.isLoading ||
        state.mismoEdificio ||
        ref.read(cambioGrafoProvider)) {
      return;
    }
    final edificios = ref.read(edificiosCampusProvider).value;
    final accesos = ref.read(accesosRutaProvider).value;
    final destino = resolverAcceso(
      edificios ?? [],
      accesos ?? {},
      state.destino?.edificioId,
      nivel: state.destino?.nivel,
    );
    final accesoOrigen = resolverAcceso(
      edificios ?? [],
      accesos ?? {},
      state.origenCatalogo?.edificioId,
      nivel: state.origenCatalogo?.nivel,
    );
    if (destino == null ||
        accesoOrigen?.edificioId == destino.edificioId ||
        (!state.origenGps && accesoOrigen == null)) {
      return;
    }

    final solicitud = ++_solicitud;
    final anterior = state.ruta;
    _actualizarRuta(const AsyncLoading());
    RoutingServiceLocal? local;
    try {
      final OrigenRuta origen;
      if (state.origenGps) {
        var gps = ref.read(posicionActualProvider).value;
        if (gps == null || !_reciente(gps)) {
          await ref.read(posicionActualProvider.notifier).obtener();
          if (!_vigente(solicitud)) return;
          gps = ref.read(posicionActualProvider).value;
        }
        if (gps == null || !_reciente(gps)) {
          _actualizarRuta(anterior);
          return;
        }
        origen = gps;
      } else {
        origen = OrigenEdificio(accesoOrigen!);
      }

      final motor = ref.read(routingServiceProvider);
      if (motor is RoutingServiceLocal) {
        validarPuntosRuta(origen, destino);
        local = motor;
        if (!local.inicializado) {
          _actualizarRuta(
            const AsyncLoading(),
            motorLocal: FaseMotorLocal.inicializando,
          );
          await local.inicializar();
          if (!_vigente(solicitud)) return;
        }
        _actualizarRuta(
          const AsyncLoading(),
          motorLocal: FaseMotorLocal.disponible,
        );
      }
      final resultado = await motor.calcular(origen: origen, destino: destino);
      if (_vigente(solicitud)) _actualizarRuta(AsyncData(resultado));
    } catch (error, stackTrace) {
      if (_vigente(solicitud)) {
        _actualizarRuta(
          AsyncError(error, stackTrace),
          motorLocal: local == null
              ? null
              : local.inicializado
              ? FaseMotorLocal.disponible
              : FaseMotorLocal.noDisponible,
        );
      }
    }
  }

  bool _reciente(OrigenGps gps) {
    final edad = DateTime.now().difference(gps.fecha);
    return edad <= UbicacionMovil.vigencia &&
        edad >= const Duration(seconds: -5);
  }

  void _actualizarRuta(
    AsyncValue<ResultadoRuta?> resultado, {
    int? paso,
    FaseMotorLocal? motorLocal,
  }) {
    state = EstadoRuta(
      activo: true,
      origenCatalogo: state.origenCatalogo,
      origenGps: state.origenGps,
      destino: state.destino,
      ruta: resultado,
      motorLocal: motorLocal ?? state.motorLocal,
      paso: paso,
    );
  }

  void cancelarRuta() {
    _solicitud++;
    _actualizarRuta(
      const AsyncData(null),
      motorLocal: FaseMotorLocal.pendiente,
    );
  }

  void cerrar() {
    _solicitud++;
    state = const EstadoRuta();
  }

  void iniciarGuiado() {
    if (ref.read(cambioGrafoProvider)) return;
    if (state.ruta.value?.instrucciones.isNotEmpty ?? false) {
      _actualizarRuta(state.ruta, paso: 0);
    }
  }

  void avanzar() {
    final paso = state.paso;
    if (paso != null && paso + 1 < state.ruta.value!.instrucciones.length) {
      _actualizarRuta(state.ruta, paso: paso + 1);
    }
  }

  void finalizarGuiado() => _actualizarRuta(state.ruta);
}
