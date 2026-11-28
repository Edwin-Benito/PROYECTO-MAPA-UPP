import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/repositories/routing_service.dart';

final ubicacionMovilProvider = Provider((ref) => const UbicacionMovil());

class UbicacionMovil {
  const UbicacionMovil();

  static const _canal = MethodChannel('potro_mapa/ubicacion');

  Future<OrigenGps> obtenerActual() async {
    final datos = await _canal.invokeMapMethod<String, num>('obtenerActual');
    final lat = datos?['lat']?.toDouble();
    final lng = datos?['lng']?.toDouble();
    final marca = datos?['fecha']?.toInt();
    final precision = datos?['precision']?.toDouble();
    if (lat == null ||
        lng == null ||
        marca == null ||
        precision == null ||
        !lat.isFinite ||
        !lng.isFinite ||
        lat.abs() > 90 ||
        lng.abs() > 180) {
      throw const FormatException('Posición incompleta');
    }
    final fecha = DateTime.fromMillisecondsSinceEpoch(marca);
    final antiguedad = DateTime.now().difference(fecha);
    if (antiguedad > const Duration(seconds: 30) ||
        antiguedad < const Duration(seconds: -5)) {
      throw PlatformException(code: 'antigua');
    }
    if (!precision.isFinite || precision <= 0 || precision > 60) {
      throw PlatformException(code: 'imprecisa');
    }
    return OrigenGps(LatLng(lat, lng), precision, fecha);
  }
}

String mensajeUbicacion(Object error) => switch (error) {
  PlatformException(code: 'denegado') =>
    'Permite el acceso a tu ubicación desde Ajustes o elige un edificio.',
  PlatformException(code: 'desactivado') =>
    'Activa los servicios de ubicación o elige un edificio.',
  PlatformException(code: 'imprecisa') =>
    'La señal es imprecisa. Activa la ubicación precisa y vuelve a intentar.',
  PlatformException(code: 'antigua') =>
    'La posición ya no es reciente. Vuelve a intentar.',
  _ => 'No se pudo obtener tu ubicación. Intenta al aire libre o elige un edificio.',
};
