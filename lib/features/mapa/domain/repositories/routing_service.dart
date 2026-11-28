import 'package:latlong2/latlong.dart';

/// Selección de catálogo, independiente del acceso que usa el motor.
final class DestinoCatalogo {
  const DestinoCatalogo({
    required this.edificioId,
    required this.nombre,
    this.edificio = '',
    this.tipo = '',
    this.categoria = 'edificio',
    this.espacioId,
    this.espacioPadreId,
    this.piso,
    this.nivel,
    this.indicaciones,
  });

  final String edificioId, nombre, edificio, tipo, categoria;
  final String? espacioId, espacioPadreId, piso, indicaciones;
  final int? nivel;

  String? get detalleId => espacioPadreId ?? espacioId;
  String get contexto => [
    if (edificio.isNotEmpty && edificio != nombre) edificio,
    if (piso case final piso?) piso,
    if (tipo.isNotEmpty) tipo,
  ].join(' · ');
}

bool coordenadaValida(LatLng punto) =>
    punto.latitude.isFinite &&
    punto.longitude.isFinite &&
    punto.latitude.abs() <= 90 &&
    punto.longitude.abs() <= 180;

/// Acceso exterior confirmado por una fuente de datos verificada.
typedef AccesoExterior = ({String id, String edificioId, LatLng coordenadas});

sealed class OrigenRuta {
  const OrigenRuta();
}

final class OrigenGps extends OrigenRuta {
  const OrigenGps(this.coordenadas, this.precisionMetros, this.fecha);

  final LatLng coordenadas;
  final double precisionMetros;
  final DateTime fecha;
}

final class OrigenEdificio extends OrigenRuta {
  const OrigenEdificio(this.acceso);

  final AccesoExterior acceso;
}

typedef InstruccionRuta = ({
  String texto,
  int? tipo,
  double distanciaMetros,
  Duration duracion,
});

typedef ResultadoRuta = ({
  List<LatLng> geometria,
  double distanciaMetros,
  Duration duracion,
  List<InstruccionRuta> instrucciones,
});

/// Una implementación devuelve geometría peatonal o comunica un error.
abstract interface class RoutingService {
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  });
}

enum TipoErrorRuta {
  configuracion,
  esperaAgotada,
  desconectado,
  servidor,
  respuestaInvalida,
  sinRuta,
  fueraDeCobertura,
  distanciaMaxima,
  sinCaminosCercanos,
  solicitudInvalida,
}

final class ErrorRuta implements Exception {
  const ErrorRuta(this.tipo);

  final TipoErrorRuta tipo;

  String get mensaje => switch (tipo) {
    TipoErrorRuta.configuracion =>
      'Configura la conexión con el motor de rutas.',
    TipoErrorRuta.esperaAgotada =>
      'El motor tardó demasiado. Vuelve a calcular.',
    TipoErrorRuta.desconectado => 'No hay conexión con el motor de rutas.',
    TipoErrorRuta.servidor =>
      'El motor rechazó la solicitud. Vuelve a intentar.',
    TipoErrorRuta.respuestaInvalida => 'El motor devolvió una ruta incompleta.',
    TipoErrorRuta.sinRuta =>
      'No se encontró una ruta peatonal entre estos puntos.',
    TipoErrorRuta.fueraDeCobertura => 'Algún punto está fuera del extracto peatonal. Elige un espacio universitario.',
    TipoErrorRuta.distanciaMaxima =>
      'El trayecto supera el límite peatonal. Revisa el origen y el destino.',
    TipoErrorRuta.sinCaminosCercanos =>
      'No hay caminos peatonales adecuados cerca de uno de los puntos.',
    TipoErrorRuta.solicitudInvalida =>
      'Las coordenadas o la solicitud de ruta son inválidas.',
  };
}
