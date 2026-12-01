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

enum MotorRuta { http, offline }

typedef ContextoRuta = ({
  LatLng origen,
  LatLng destino,
  CoberturaGrafo cobertura,
  MotorRuta motor,
});

final class ResultadoRuta {
  const ResultadoRuta({
    required this.geometria,
    required this.distanciaMetros,
    required this.duracion,
    required this.instrucciones,
    this.contexto,
  });

  final List<LatLng> geometria;
  final double distanciaMetros;
  final Duration duracion;
  final List<InstruccionRuta> instrucciones;
  final ContextoRuta? contexto;

  LatLng get origenAjustado => geometria.first;
  LatLng get destinoAjustado => geometria.last;
}

/// Una implementación devuelve geometría peatonal o comunica un error.
abstract interface class RoutingService {
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  });
}

/// Motor local que necesita preparar recursos antes del primer cálculo.
abstract interface class RoutingServiceLocal implements RoutingService {
  bool get inicializado;
  Future<void> inicializar();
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
  plataformaNoCompatible,
  motorLocalNoIncluido,
  motorLocalNoDisponible,
  grafoAusente,
  grafoCorrupto,
  grafoIncompatible,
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
    TipoErrorRuta.plataformaNoCompatible =>
      'El motor offline experimental solo está disponible en Android.',
    TipoErrorRuta.motorLocalNoIncluido =>
      'Instala una compilación Android con el motor offline experimental.',
    TipoErrorRuta.motorLocalNoDisponible =>
      'No se pudo usar el motor offline. Vuelve a intentar.',
    TipoErrorRuta.grafoAusente => 'Faltan archivos del grafo offline.',
    TipoErrorRuta.grafoCorrupto => 'El grafo offline está dañado.',
    TipoErrorRuta.grafoIncompatible =>
      'La versión del grafo offline no es compatible con este motor.',
  };
}

/// Envolvente de extracción asociada al SHA-256 del PBF o del tar local. La red puede
/// tener discontinuidades dentro del rectángulo.
final class CoberturaGrafo {
  const CoberturaGrafo._(
    this.version,
    this.suroeste,
    this.noreste,
    this.distribucion,
  );
  final String version;
  final LatLng suroeste, noreste;
  final int? distribucion;

  static CoberturaGrafo? leer(
    String version,
    String bbox, {
    int? distribucion,
  }) {
    if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(version)) return null;
    final partes = bbox.split(',').map(double.tryParse).toList();
    if (partes case [
      final double oeste,
      final double sur,
      final double este,
      final double norte,
    ]) {
      final so = LatLng(sur, oeste);
      final ne = LatLng(norte, este);
      if (coordenadaValida(so) &&
          coordenadaValida(ne) &&
          oeste < este &&
          sur < norte) {
        return CoberturaGrafo._(version, so, ne, distribucion);
      }
    }
    return null;
  }

  bool contiene(LatLng punto) =>
      coordenadaValida(punto) &&
      punto.latitude >= suroeste.latitude &&
      punto.latitude <= noreste.latitude &&
      punto.longitude >= suroeste.longitude &&
      punto.longitude <= noreste.longitude;
}
