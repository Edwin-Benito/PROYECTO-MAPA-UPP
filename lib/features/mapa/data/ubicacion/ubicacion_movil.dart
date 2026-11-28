import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/repositories/routing_service.dart';

final ubicacionMovilProvider = Provider((ref) => const UbicacionMovil());

class UbicacionMovil {
  const UbicacionMovil();

  static const _canal = MethodChannel('potro_mapa/ubicacion');

  static const _eventos = EventChannel('potro_mapa/ubicacion/eventos');

  Stream<OrigenGps> observar() => _eventos.receiveBroadcastStream().map(
    (datos) => _validar(datos is Map ? datos : null, evento: true),
  );

  Future<bool> tienePermiso() async {
    try {
      return await _canal.invokeMethod<bool>('autorizada') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<OrigenGps> obtenerActual() async {
    final datos = await _canal
        .invokeMapMethod<String, num>('obtenerActual')
        .timeout(const Duration(seconds: 45));
    return _validar(datos);
  }

  static const vigencia = Duration(seconds: 30);

  static OrigenGps _validar(Map? datos, {bool evento = false}) {
    double? numero(String clave) => switch (datos?[clave]) {
      final num valor => valor.toDouble(),
      _ => null,
    };
    final lat = numero('lat');
    final lng = numero('lng');
    final marca = numero('fecha');
    final precision = numero('precision');
    if (lat == null ||
        lng == null ||
        marca == null ||
        !marca.isFinite ||
        marca.abs() > 8640000000000000 ||
        precision == null ||
        !coordenadaValida(LatLng(lat, lng))) {
      throw PlatformException(code: 'invalida');
    }
    final fecha = DateTime.fromMillisecondsSinceEpoch(marca.toInt());
    final antiguedad = DateTime.now().difference(fecha);
    if (antiguedad > vigencia || antiguedad < const Duration(seconds: -5)) {
      throw PlatformException(code: 'antigua');
    }
    if (!precision.isFinite || precision <= 0 || precision > 60) {
      throw PlatformException(code: evento ? 'precision_muestra' : 'imprecisa');
    }
    return OrigenGps(LatLng(lat, lng), precision, fecha);
  }

  Future<void> cancelar() async {
    try {
      await _canal.invokeMethod<void>('cancelar');
    } on MissingPluginException {
      // El canal solo está disponible en Android e iOS.
    } on PlatformException {
      // La solicitud nativa también tiene un límite de tiempo.
    }
  }
}

final posicionActualProvider =
    NotifierProvider<PosicionActual, AsyncValue<OrigenGps?>>(
      PosicionActual.new,
    );

class PosicionActual extends Notifier<AsyncValue<OrigenGps?>> {
  Timer? _caducidad;
  Future<void>? _enCurso;
  StreamSubscription<OrigenGps>? _flujo;
  OrigenGps? _ultima;
  int _solicitud = 0;
  int _observacion = 0;
  bool _visible = false;
  bool _activo = false;
  bool _autorizado = false;

  @override
  AsyncValue<OrigenGps?> build() {
    final servicio = ref.read(ubicacionMovilProvider);
    ref.onDispose(() {
      _caducidad?.cancel();
      _detener();
      if (_enCurso != null) unawaited(servicio.cancelar());
    });
    return const AsyncData(null);
  }

  void presencia({required bool visible, required bool activo}) {
    final entrando = visible && activo && (!_visible || !_activo);
    _visible = visible;
    _activo = activo;
    if (!visible || !activo) {
      _detener();
    } else if (_enCurso == null) {
      if (_autorizado) {
        _observar();
      } else if (entrando) {
        _comprobarPermiso();
      }
    }
  }

  Future<void> _comprobarPermiso() async {
    final id = _observacion;
    final concedido = await ref.read(ubicacionMovilProvider).tienePermiso();
    if (!ref.mounted || id != _observacion || _enCurso != null || !concedido) {
      return;
    }
    _autorizado = true;
    _observar();
  }

  Future<void> obtener() => _enCurso ??= _capturar();

  Future<void> _capturar() async {
    final id = ++_solicitud;
    final servicio = ref.read(ubicacionMovilProvider);
    _caducidad?.cancel();
    state = const AsyncLoading();
    _detener();
    try {
      final posicion = await servicio.obtenerActual();
      if (!ref.mounted || id != _solicitud) return;
      _autorizado = true;
      _publicar(posicion);
    } catch (error, stack) {
      if (!ref.mounted || id != _solicitud) return;
      if (error is TimeoutException) await servicio.cancelar();
      if (ref.mounted && id == _solicitud) _error(error, stack);
    } finally {
      if (id == _solicitud) {
        _enCurso = null;
        _observar();
      }
    }
  }

  void _publicar(OrigenGps posicion) {
    if (_ultima case final anterior?
        when posicion.fecha.isBefore(anterior.fecha)) {
      if (!state.isLoading) return;
      posicion = anterior;
    }
    _ultima = posicion;
    state = AsyncData(posicion);
    _caducidad?.cancel();
    _caducidad = Timer(
      posicion.fecha.add(UbicacionMovil.vigencia).difference(DateTime.now()),
      () {
        if (ref.mounted) {
          state = AsyncError(
            PlatformException(code: 'antigua'),
            StackTrace.current,
          );
        }
      },
    );
  }

  void _error(Object error, StackTrace stack) {
    _caducidad?.cancel();
    if (error is PlatformException &&
        {'denegado', 'denegado_permanente', 'imprecisa'}.contains(error.code)) {
      _autorizado = false;
      _ultima = null;
    }
    state = AsyncError(error, stack);
  }

  void _detener() {
    _observacion++;
    final flujo = _flujo;
    _flujo = null;
    unawaited(flujo?.cancel());
  }

  void _observar() {
    if (!_visible || !_activo || !_autorizado || _flujo != null) return;
    final id = ++_observacion;
    _flujo = ref
        .read(ubicacionMovilProvider)
        .observar()
        .listen(
          (posicion) {
            if (ref.mounted && id == _observacion) _publicar(posicion);
          },
          onError: (Object error, StackTrace stack) {
            if (!ref.mounted || id != _observacion) return;
            if (error is PlatformException &&
                {
                  'antigua',
                  'invalida',
                  'precision_muestra',
                }.contains(error.code)) {
              return;
            }
            _error(error, stack);
            _detener();
          },
          onDone: () {
            if (id == _observacion) _flujo = null;
          },
        );
  }

  void salirDelMapa() {
    _visible = false;
    if (ref.mounted) suspender();
  }

  void suspender() {
    _activo = false;
    _solicitud++;
    _detener();
    _caducidad?.cancel();
    if (_enCurso != null) {
      unawaited(ref.read(ubicacionMovilProvider).cancelar());
    }
    _enCurso = null;
    if (state.isLoading || state.hasError || state.value != null) {
      state = const AsyncData(null);
    }
  }
}

String mensajeUbicacion(Object error) => switch (error) {
  PlatformException(code: 'denegado') =>
    'Permite el acceso a tu ubicación o elige un espacio.',
  PlatformException(code: 'denegado_permanente') =>
    'Permite el acceso a tu ubicación desde Ajustes o elige un espacio.',
  PlatformException(code: 'timeout') || TimeoutException() =>
    'Se agotó el tiempo para obtener una posición. Vuelve a intentar.',
  PlatformException(code: 'invalida') =>
    'El dispositivo devolvió coordenadas inválidas. Vuelve a intentar.',
  PlatformException(code: 'desactivado') =>
    'Activa los servicios de ubicación o elige un espacio.',
  PlatformException(code: 'imprecisa') =>
    'La señal es imprecisa. Activa la ubicación precisa y vuelve a intentar.',
  PlatformException(code: 'antigua') =>
    'La posición ya no es reciente. Vuelve a intentar.',
  _ => 'No se pudo obtener tu ubicación. Intenta al aire libre o elige un espacio.',
};
