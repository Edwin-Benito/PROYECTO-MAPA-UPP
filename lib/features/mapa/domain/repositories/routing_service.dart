import 'package:latlong2/latlong.dart';

/// Identidad del destino de catálogo, independiente del punto de llegada.
typedef DestinoCatalogo = ({
  String edificioId,
  String nombre,
  String? espacioId,
  String? piso,
  String? indicaciones,
});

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
