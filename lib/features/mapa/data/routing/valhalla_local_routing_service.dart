import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/repositories/routing_service.dart';
import 'gestion_grafo_android.dart';
import 'valhalla_codec.dart';

final class ValhallaLocalRoutingService implements RoutingServiceLocal {
  ValhallaLocalRoutingService({required this.esAndroid});

  final bool esAndroid;
  Future<CoberturaGrafo>? _inicializacion;
  bool _inicializado = false;

  @override
  bool get inicializado => _inicializado;

  @override
  Future<void> inicializar() => _traducirErrores(() async {
    await _obtenerCobertura();
  });

  @override
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  }) async {
    if (!esAndroid) {
      throw const ErrorRuta(TipoErrorRuta.plataformaNoCompatible);
    }
    final inicio = validarPuntosRuta(origen, destino);
    return _traducirErrores(() async {
      var zona = await _obtenerCobertura();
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
    });
  }

  Future<T> _traducirErrores<T>(Future<T> Function() accion) async {
    Future<CoberturaGrafo>? intento;
    try {
      final resultado = accion();
      intento = _inicializacion;
      return await resultado;
    } on MissingPluginException {
      if (identical(intento, _inicializacion)) _olvidarInicializacion();
      throw const ErrorRuta(TipoErrorRuta.motorLocalNoIncluido);
    } on PlatformException catch (error) {
      final tipo = switch (error.code) {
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
      };
      if (identical(intento, _inicializacion) &&
          (tipo == TipoErrorRuta.motorLocalNoDisponible ||
              tipo == TipoErrorRuta.motorLocalNoIncluido ||
              tipo == TipoErrorRuta.grafoAusente ||
              tipo == TipoErrorRuta.grafoCorrupto ||
              tipo == TipoErrorRuta.grafoIncompatible)) {
        _olvidarInicializacion();
      }
      throw ErrorRuta(tipo);
    } on FormatException {
      throw const ErrorRuta(TipoErrorRuta.respuestaInvalida);
    } on TypeError {
      throw const ErrorRuta(TipoErrorRuta.respuestaInvalida);
    }
  }

  Future<CoberturaGrafo> _obtenerCobertura() {
    if (!esAndroid) {
      throw const ErrorRuta(TipoErrorRuta.plataformaNoCompatible);
    }
    return _inicializacion ??= _inicializar();
  }

  void _olvidarInicializacion() {
    _inicializacion = null;
    _inicializado = false;
  }

  Future<CoberturaGrafo> _inicializar() async {
    try {
      final datos = await canalRutasOffline.invokeMapMethod<String, String>(
        'initialize',
      );
      final cobertura = _leerCobertura(datos ?? const {});
      _inicializado = true;
      return cobertura;
    } catch (_) {
      // Las rutas simultáneas comparten el intento. El siguiente cálculo puede reintentar.
      _olvidarInicializacion();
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
