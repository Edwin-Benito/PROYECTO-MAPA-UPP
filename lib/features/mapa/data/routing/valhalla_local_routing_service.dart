import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/repositories/routing_service.dart';
import 'valhalla_codec.dart';

final class ValhallaLocalRoutingService implements RoutingService {
  ValhallaLocalRoutingService({required this.esAndroid});

  final bool esAndroid;
  static const _canal = MethodChannel('potro_mapa/rutas_offline');
  Future<CoberturaGrafo>? _inicializacion;

  @override
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  }) async {
    if (!esAndroid) {
      throw const ErrorRuta(TipoErrorRuta.plataformaNoCompatible);
    }
    final inicio = validarPuntosRuta(origen, destino);
    try {
      final zona = await (_inicializacion ??= _inicializar());
      if (!zona.contiene(inicio) || !zona.contiene(destino.coordenadas)) {
        throw const ErrorRuta(TipoErrorRuta.fueraDeCobertura);
      }
      final respuesta = await _canal.invokeMethod<String>('route', {
        'request': solicitudValhalla(inicio, destino.coordenadas),
      });
      if (respuesta == null) throw const FormatException('Falta la respuesta');
      final cuerpo = jsonDecode(respuesta);
      if (cuerpo is Map && cuerpo.containsKey('error_code')) {
        throw ErrorRuta(
          errorValhalla(
            cuerpo['error_code'],
            TipoErrorRuta.motorLocalNoDisponible,
          ),
        );
      }
      return leerRutaValhalla(cuerpo, (
        origen: inicio,
        destino: destino.coordenadas,
        cobertura: zona,
        motor: MotorRuta.offline,
      ));
    } on MissingPluginException {
      throw const ErrorRuta(TipoErrorRuta.motorLocalNoIncluido);
    } on PlatformException catch (error) {
      if (error.code == 'not_initialized') _inicializacion = null;
      throw ErrorRuta(switch (error.code) {
        'graph_missing' => TipoErrorRuta.grafoAusente,
        'graph_corrupt' => TipoErrorRuta.grafoCorrupto,
        'graph_incompatible' => TipoErrorRuta.grafoIncompatible,
        'not_included' => TipoErrorRuta.motorLocalNoIncluido,
        'out_of_coverage' => TipoErrorRuta.fueraDeCobertura,
        'invalid_request' => TipoErrorRuta.solicitudInvalida,
        'invalid_response' => TipoErrorRuta.respuestaInvalida,
        'engine_error' => errorValhalla(
          error.details,
          TipoErrorRuta.motorLocalNoDisponible,
        ),
        _ => TipoErrorRuta.motorLocalNoDisponible,
      });
    } on FormatException {
      throw const ErrorRuta(TipoErrorRuta.respuestaInvalida);
    } on TypeError {
      throw const ErrorRuta(TipoErrorRuta.respuestaInvalida);
    }
  }

  Future<CoberturaGrafo> _inicializar() async {
    try {
      final datos = await _canal.invokeMapMethod<String, String>('initialize');
      final zona = CoberturaGrafo.leer(
        datos?['sha256'] ?? '',
        datos?['bbox'] ?? '',
      );
      if (zona == null) throw const FormatException('Cobertura local inválida');
      return zona;
    } catch (_) {
      // Las rutas simultáneas comparten el intento. El siguiente cálculo puede reintentar.
      _inicializacion = null;
      rethrow;
    }
  }
}
