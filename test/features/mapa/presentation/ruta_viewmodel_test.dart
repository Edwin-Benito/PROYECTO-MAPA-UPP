import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:potro_mapa/features/mapa/data/routing/accesos_ruta.dart';
import 'package:potro_mapa/features/mapa/data/routing/routing_providers.dart';
import 'package:potro_mapa/features/mapa/data/ubicacion/ubicacion_movil.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';
import 'package:potro_mapa/features/mapa/domain/repositories/routing_service.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/ruta_viewmodel.dart';

const _doc = DestinoCatalogo(
  edificioId: 'doc',
  nombre: 'Docencia 1',
  espacioId: null,
  piso: null,
  indicaciones: null,
);
const _bib = DestinoCatalogo(
  edificioId: 'bib',
  nombre: 'Biblioteca',
  espacioId: null,
  piso: null,
  indicaciones: null,
);
const _aula = DestinoCatalogo(
  edificioId: 'bib',
  nombre: 'Sala de estudio',
  espacioId: 'aula',
  edificio: 'Biblioteca',
  tipo: 'Aula',
  piso: 'Planta alta',
  nivel: 2,
  indicaciones: 'Sube por la escalera.',
);
const _ruta = ResultadoRuta(
  geometria: [LatLng(19.9787, -98.6862), LatLng(19.9801, -98.6838)],
  distanciaMetros: 200.0,
  duracion: Duration(minutes: 3),
  instrucciones: [
    (
      texto: 'Sigue recto.',
      tipo: null,
      distanciaMetros: 80.0,
      duracion: Duration(minutes: 1),
    ),
    (
      texto: 'Gira a la derecha.',
      tipo: null,
      distanciaMetros: 120.0,
      duracion: Duration(minutes: 2),
    ),
    (
      texto: 'Llegaste.',
      tipo: null,
      distanciaMetros: 0.0,
      duracion: Duration.zero,
    ),
  ],
);

class _Motor implements RoutingService {
  final solicitudes = <Completer<ResultadoRuta>>[];
  OrigenRuta? origen;
  AccesoExterior? destino;

  @override
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  }) {
    this.origen = origen;
    this.destino = destino;
    final solicitud = Completer<ResultadoRuta>();
    solicitudes.add(solicitud);
    return solicitud.future;
  }
}

class _MotorLocal extends _Motor implements RoutingServiceLocal {
  final intentos = <Completer<void>>[];

  @override
  bool inicializado = false;

  @override
  Future<void> inicializar() async {
    final intento = Completer<void>();
    intentos.add(intento);
    await intento.future;
    inicializado = true;
  }
}

class _Gps extends UbicacionMovil {
  _Gps(this.posicion);
  OrigenGps posicion;
  final eventos = StreamController<OrigenGps>.broadcast();

  @override
  Stream<OrigenGps> observar() => eventos.stream;

  @override
  Future<bool> tienePermiso() async => false;

  @override
  Future<OrigenGps> obtenerActual() async => posicion;
}

Future<ProviderContainer> _crear(
  _Motor motor, {
  bool verificados = true,
  _Gps? gps,
}) async {
  final container = ProviderContainer.test(
    overrides: [
      edificiosCampusProvider.overrideWithValue(
        const AsyncData([
          Edificio(id: 'doc', nombre: 'Docencia 1', codigo: 'DOC-1'),
          Edificio(id: 'bib', nombre: 'Biblioteca', codigo: 'BIB-01'),
        ]),
      ),
      accesosRutaProvider.overrideWith(
        (ref) => verificados
            ? const {
                'DOC-1': (
                  id: 'doc-entrada',
                  coordenadas: LatLng(19.9787, -98.6862),
                ),
                'BIB-01': (
                  id: 'bib-entrada',
                  coordenadas: LatLng(19.9801, -98.6838),
                ),
              }
            : const {},
      ),
      routingServiceProvider.overrideWithValue(motor),
      if (gps != null) ubicacionMovilProvider.overrideWithValue(gps),
    ],
  );
  await container.read(accesosRutaProvider.future);
  return container;
}

void main() {
  test(
    'prepara el motor local y reintenta con las mismas selecciones',
    () async {
      final motor = _MotorLocal();
      final container = await _crear(motor);
      final vm = container.read(rutaViewModelProvider.notifier);
      EstadoRuta estado() => container.read(rutaViewModelProvider);
      vm.abrir(_aula);
      vm.elegirOrigen(_doc);

      final fallida = vm.calcular();
      expect(estado().motorLocal, FaseMotorLocal.inicializando);
      expect(estado().ruta.isLoading, isTrue);
      await vm.calcular();
      expect(motor.intentos, hasLength(1));
      expect(motor.solicitudes, isEmpty);
      const error = ErrorRuta(TipoErrorRuta.grafoCorrupto);
      motor.intentos.single.completeError(error);
      await fallida;
      expect(estado().motorLocal, FaseMotorLocal.noDisponible);
      expect(estado().ruta.error, same(error));
      expect((estado().origenCatalogo, estado().destino), (_doc, _aula));

      final nueva = vm.calcular();
      motor.intentos.last.complete();
      await Future<void>.delayed(Duration.zero);
      expect(estado().ruta.isLoading, isTrue);
      expect(estado().motorLocal, FaseMotorLocal.disponible);
      motor.solicitudes.single.complete(_ruta);
      await nueva;
      expect(estado().ruta.value, _ruta);

      final siguiente = vm.calcular();
      expect(motor.intentos, hasLength(2));
      motor.solicitudes.last.complete(_ruta);
      await siguiente;
    },
  );

  test(
    'un cambio de grafo invalida la preparación que sigue en vuelo',
    () async {
      final motor = _MotorLocal();
      final container = await _crear(motor);
      final vm = container.read(rutaViewModelProvider.notifier);
      final cambio = container.read(cambioGrafoProvider.notifier);
      vm.abrir(_bib);
      vm.elegirOrigen(_doc);
      final pendiente = vm.calcular();
      cambio.establecer(true);
      vm.cancelarRuta();
      motor.intentos.single.complete();
      await pendiente;
      await vm.calcular();
      expect(motor.solicitudes, isEmpty);
      expect(container.read(rutaViewModelProvider).ruta.value, isNull);

      cambio.establecer(false);
      final nueva = vm.calcular();
      motor.solicitudes.single.complete(_ruta);
      await nueva;
      expect(container.read(rutaViewModelProvider).ruta.value, _ruta);
    },
  );

  test('reservar el cálculo incluye la espera por una posición GPS', () async {
    final inicio = OrigenGps(_ruta.geometria.first, 10, DateTime.now());
    final gps = _Gps(inicio);
    addTearDown(gps.eventos.close);
    final motor = _Motor();
    final container = await _crear(motor, gps: gps);
    final vm = container.read(rutaViewModelProvider.notifier);
    vm.abrir(_bib);
    final elegirGps = vm.usarGps();
    final ruta = vm.calcular();
    expect(container.read(rutaViewModelProvider).ruta.isLoading, isTrue);
    await vm.calcular();
    await elegirGps;
    await Future<void>.delayed(Duration.zero);
    motor.solicitudes.single.complete(_ruta);
    await ruta;
    expect(motor.origen, inicio);
  });

  test('conserva el contexto e intercambia selecciones de catálogo', () async {
    final container = await _crear(_Motor());
    final vm = container.read(rutaViewModelProvider.notifier);
    vm.abrir(_aula);
    vm.elegirOrigen(_doc);
    vm.intercambiar();
    expect(container.read(rutaViewModelProvider).destino, _doc);
    final origen = container.read(rutaViewModelProvider).origenCatalogo!;
    expect(
      (origen.espacioId, origen.edificio, origen.nivel),
      ('aula', 'Biblioteca', 2),
    );
    vm.elegirOrigen(_doc);
    vm.elegirDestino(_bib);
    vm.intercambiar();
    expect(container.read(rutaViewModelProvider).destino, _doc);
    expect(container.read(rutaViewModelProvider).origenCatalogo, _bib);
  });

  test(
    'carga, ignora respuestas obsoletas y permite reintentar tras errores',
    () async {
      final motor = _Motor();
      final container = await _crear(motor);
      final vm = container.read(rutaViewModelProvider.notifier);
      vm.abrir(_bib);
      vm.elegirOrigen(_doc);
      final pasada = vm.calcular();
      expect(container.read(rutaViewModelProvider).ruta.isLoading, isTrue);
      vm.elegirDestino(_aula);
      final actual = vm.calcular();
      motor.solicitudes.first.complete(_ruta);
      await pasada;
      expect(container.read(rutaViewModelProvider).ruta.isLoading, isTrue);
      motor.solicitudes.last.completeError(
        const ErrorRuta(TipoErrorRuta.sinRuta),
      );
      await actual;
      expect(container.read(rutaViewModelProvider).ruta.hasError, isTrue);

      final reintento = vm.calcular();
      expect((motor.origen as OrigenEdificio).acceso.id, 'doc-entrada');
      expect(motor.destino?.id, 'bib-entrada');
      motor.solicitudes.last.complete(_ruta);
      await reintento;
      expect(container.read(rutaViewModelProvider).ruta.value, _ruta);

      final cancelada = vm.calcular();
      vm.cancelarRuta();
      motor.solicitudes.last.complete(_ruta);
      await cancelada;
      expect(container.read(rutaViewModelProvider).ruta.value, isNull);
    },
  );

  test(
    'dos espacios del mismo edificio excluyen el cálculo exterior',
    () async {
      final motor = _Motor();
      final container = await _crear(motor);
      final vm = container.read(rutaViewModelProvider.notifier);
      vm.abrir(_aula);
      vm.elegirOrigen(
        const DestinoCatalogo(
          edificioId: 'bib',
          nombre: 'Consulta',
          espacioId: 'consulta',
          nivel: 1,
        ),
      );
      await vm.calcular();
      expect(container.read(rutaViewModelProvider).mismoEdificio, isTrue);
      expect(motor.solicitudes, isEmpty);
    },
  );

  test('confirma los pasos y conserva el resumen al finalizar', () async {
    final motor = _Motor();
    final container = await _crear(motor);
    final vm = container.read(rutaViewModelProvider.notifier);
    vm.abrir(_aula);
    vm.elegirOrigen(_doc);
    final pendiente = vm.calcular();
    motor.solicitudes.single.complete(_ruta);
    await pendiente;
    vm.iniciarGuiado();
    expect(container.read(rutaViewModelProvider).paso, 0);
    expect(container.read(rutaViewModelProvider).distanciaRestante, 200);
    vm.avanzar();
    expect(container.read(rutaViewModelProvider).distanciaRestante, 120);
    vm.avanzar();
    vm.avanzar();
    expect(container.read(rutaViewModelProvider).paso, 2);
    expect(container.read(rutaViewModelProvider).distanciaRestante, 0);
    vm.finalizarGuiado();
    expect(container.read(rutaViewModelProvider).paso, isNull);
    expect(container.read(rutaViewModelProvider).ruta.value, _ruta);
  });

  test(
    'el GPS actualizado conserva el origen hasta recalcular a petición',
    () async {
      final inicial = OrigenGps(_ruta.geometria.first, 10, DateTime.now());
      final siguiente = OrigenGps(
        const LatLng(19.979, -98.685),
        8,
        DateTime.now(),
      );
      final gps = _Gps(inicial);
      addTearDown(gps.eventos.close);
      final motor = _Motor();
      final container = await _crear(motor, gps: gps);
      final ubicacion = container.read(posicionActualProvider.notifier);
      ubicacion.presencia(visible: true, activo: true);
      final vm = container.read(rutaViewModelProvider.notifier);
      vm.abrir(_aula);
      await vm.usarGps();
      final calculo = vm.calcular();
      expect(motor.origen, same(inicial));
      motor.solicitudes.single.complete(_ruta);
      await calculo;
      vm.iniciarGuiado();
      gps.eventos.add(siguiente);
      await Future<void>.delayed(Duration.zero);
      final estado = container.read(rutaViewModelProvider);
      expect(motor.solicitudes, hasLength(1));
      expect(estado.ruta.value!.geometria.first, inicial.coordenadas);
      expect(estado.paso, 0);
      expect(container.read(posicionActualProvider).value, same(siguiente));
      vm.finalizarGuiado();
      final recalculo = vm.calcular();
      expect(motor.solicitudes, hasLength(2));
      expect(motor.origen, same(siguiente));
      motor.solicitudes.last.complete(_ruta);
      await recalculo;
      ubicacion.suspender();
    },
  );

  test(
    'excluye edificios sin acceso verificado antes de consultar el motor',
    () async {
      final motor = _Motor();
      final container = await _crear(motor, verificados: false);
      final vm = container.read(rutaViewModelProvider.notifier);
      vm.abrir(_bib);
      vm.elegirOrigen(_doc);
      await vm.calcular();
      expect(motor.solicitudes, isEmpty);
    },
  );
}
