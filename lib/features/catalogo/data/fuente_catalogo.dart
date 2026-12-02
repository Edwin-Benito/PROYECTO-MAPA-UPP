import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'snapshot_catalogo.dart';

typedef FuenteCatalogo = Future<SnapshotCatalogo> Function();

/// Lee una publicación íntegra desde una URL HTTPS pública de confianza.
final class FuenteCatalogoHttp {
  FuenteCatalogoHttp(this.url, {this.crearCliente = http.Client.new}) {
    if (url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasFragment) {
      throw ArgumentError('URL de publicación inválida.');
    }
  }

  final Uri url;
  final http.Client Function() crearCliente;

  Future<SnapshotCatalogo> cargar() async {
    final cliente = crearCliente();
    try {
      return await _descargar(cliente).timeout(const Duration(seconds: 15));
    } finally {
      cliente.close();
    }
  }

  Future<SnapshotCatalogo> _descargar(http.Client cliente) async {
    final peticion = http.Request('GET', url)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json'
      ..headers['Accept-Encoding'] = 'identity';
    final respuesta = await cliente.send(peticion);
    final longitud = respuesta.contentLength;
    if (respuesta.statusCode != 200 ||
        respuesta.headers.containsKey('content-range') ||
        (longitud != null && longitud > SnapshotCatalogo.maxBytes)) {
      throw const FormatException(
        'Respuesta de catálogo incompleta o inválida.',
      );
    }

    var bytes = 0;
    final flujo = respuesta.stream.map((fragmento) {
      bytes += fragmento.length;
      if (bytes > SnapshotCatalogo.maxBytes) {
        throw const FormatException(
          'La publicación excede el tamaño permitido.',
        );
      }
      return fragmento;
    });
    final json = await utf8.decoder.bind(flujo).join();
    if (longitud != null && longitud != bytes) {
      throw const FormatException('Tamaño inesperado de la publicación.');
    }
    return SnapshotCatalogo.decodificar(json);
  }
}
