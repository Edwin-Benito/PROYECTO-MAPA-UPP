import 'dart:async';
import 'dart:convert';
import 'dart:io' show IOException;

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../domain/repositories/routing_service.dart';
import 'valhalla_codec.dart';

export 'valhalla_codec.dart' show decodificarPolyline6;

final urlValhallaProvider = Provider<Uri?>((ref) {
  const configuracion = String.fromEnvironment('VALHALLA_BASE_URL');
  return urlValhalla(configuracion, depuracion: kDebugMode);
});

Uri? urlValhalla(String valor, {required bool depuracion}) {
  final uri = Uri.tryParse(valor.trim());
  if (uri == null ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.hasQuery) {
    return null;
  }
  const hostsLocales = {'127.0.0.1', 'localhost', '10.0.2.2'};
  if (uri.scheme == 'https' ||
      (depuracion && uri.scheme == 'http' && hostsLocales.contains(uri.host))) {
    return uri;
  }
  return null;
}

final class ValhallaRoutingService implements RoutingService {
  const ValhallaRoutingService(
    this._cliente,
    this._base, {
    required this.cobertura,
    this.timeout = const Duration(seconds: 12),
  });

  final http.Client _cliente;
  final Uri? _base;
  final Duration timeout;
  final CoberturaGrafo? cobertura;

  @override
  Future<ResultadoRuta> calcular({
    required OrigenRuta origen,
    required AccesoExterior destino,
  }) async {
    final base = _base;
    final zona = cobertura;
    if (base == null || zona == null) {
      throw const ErrorRuta(TipoErrorRuta.configuracion);
    }
    final inicio = validarPuntosRuta(origen, destino);
    if (!zona.contiene(inicio) || !zona.contiene(destino.coordenadas)) {
      throw const ErrorRuta(TipoErrorRuta.fueraDeCobertura);
    }
    final abortar = Completer<void>();
    final request =
        http.AbortableRequest(
            'POST',
            base.replace(
              pathSegments: [
                ...base.pathSegments.where((segmento) => segmento.isNotEmpty),
                'route',
              ],
            ),
            abortTrigger: abortar.future,
          )
          ..followRedirects = false
          ..headers['Content-Type'] = 'application/json'
          ..body = solicitudValhalla(inicio, destino.coordenadas);
    final http.Response respuesta;
    try {
      respuesta = await _cliente
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            timeout,
            onTimeout: () {
              abortar.complete();
              throw const ErrorRuta(TipoErrorRuta.esperaAgotada);
            },
          );
    } on http.ClientException {
      throw const ErrorRuta(TipoErrorRuta.desconectado);
    } on IOException {
      throw const ErrorRuta(TipoErrorRuta.desconectado);
    }

    try {
      final cuerpo = jsonDecode(utf8.decode(respuesta.bodyBytes));
      if (respuesta.statusCode != 200 ||
          (cuerpo is Map && cuerpo.containsKey('error_code'))) {
        final codigo = cuerpo is Map ? cuerpo['error_code'] : null;
        if (kDebugMode) {
          debugPrint(
            'Valhalla /route HTTP ${respuesta.statusCode}; código ${codigo is int ? codigo : "-"}',
          );
        }
        throw ErrorRuta(
          errorValhalla(
            codigo,
            respuesta.statusCode == 400
                ? TipoErrorRuta.solicitudInvalida
                : TipoErrorRuta.servidor,
          ),
        );
      }
      return leerRutaValhalla(cuerpo, (
        origen: inicio,
        destino: destino.coordenadas,
        cobertura: zona,
        motor: MotorRuta.http,
      ));
    } on FormatException {
      throw ErrorRuta(
        respuesta.statusCode == 200
            ? TipoErrorRuta.respuestaInvalida
            : TipoErrorRuta.servidor,
      );
    }
  }
}
