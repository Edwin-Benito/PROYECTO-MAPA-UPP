import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/repositories/routing_service.dart';
import 'gestion_grafo_android.dart';
import 'valhalla_codec.dart';

final class ValhallaLocalRoutingService implements RoutingService {
  ValhallaLocalRoutingService({required this.esAndroid});

  final bool esAndroid;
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
      var zona = await (_inicializacion ??= _inicializar());
      // El canal versionado valida con el grafo de la misma operación JNI.
      if (zona.distribucion == null &&
          (!zona.contiene(inicio) || !zona.contiene(destino.coordenadas))) {
        throw const ErrorRuta(TipoErrorRuta.fueraDeCobertura);
      }
      final respuesta = await canalRutasOffline.invokeMethod<String>('route', {
        'request': solicitudValhalla(inicio, destino.coordenadas),
      });
      if (respuesta == null) throw const FormatException('Falta la respuesta');
      var cuerpo = jsonDecode(respuesta);
      if (zona.distribucion != null) {
        if (cuerpo is! Map ||
            cuerpo['response'] is! String ||
            cuerpo['graph'] is! Map) {
          throw const FormatException(
            'Respuesta nativa sin identidad de grafo',
          );
        }
        zona = _leerCobertura(cuerpo['graph'] as Map);
        if (zona.distribucion == null ||
            !zona.contiene(inicio) ||
            !zona.contiene(destino.coordenadas)) {
          throw const FormatException('Cobertura incoherente con la ruta');
        }
        cuerpo = jsonDecode(cuerpo['response'] as String);
      }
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
      final datos = await canalRutasOffline.invokeMapMethod<String, String>(
        'initialize',
      );
      return _leerCobertura(datos ?? const {});
    } catch (_) {
      // Las rutas simultáneas comparten el intento. El siguiente cálculo puede reintentar.
      _inicializacion = null;
      rethrow;
    }
  }

  CoberturaGrafo _leerCobertura(Map<dynamic, dynamic> datos) {
    final version = datos['version'];
    final distribucion = version is String ? int.tryParse(version) : null;
    if (version != null && (distribucion == null || distribucion < 1)) {
      throw const FormatException('Versión de distribución inválida');
    }
    final zona = CoberturaGrafo.leer(
      datos['sha256'] as String? ?? '',
      datos['bbox'] as String? ?? '',
      distribucion: distribucion,
    );
    if (zona == null) throw const FormatException('Cobertura local inválida');
    return zona;
  }
}
