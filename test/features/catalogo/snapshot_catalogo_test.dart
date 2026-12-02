import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:potro_mapa/features/catalogo/data/fuente_catalogo.dart';
import 'package:potro_mapa/features/catalogo/data/snapshot_catalogo.dart';

import 'catalogo_fixture.dart';

void main() {
  test('el snapshot empaquetado contiene el inventario corroborado', () {
    final snapshot = SnapshotCatalogo.decodificar(
      File('assets/catalogo/inicial.json').readAsStringSync(),
    );
    expect(snapshot.version, 1);
    expect(
      snapshot.filas('edificios').map((e) => e['codigo']),
      unorderedEquals([
        'BIB-01',
        'CAF-01',
        'CAF-02',
        'DOC-1',
        'DOC-2',
        'MOD-01',
        'TIENDA-01',
      ]),
    );
    expect(snapshot.filas('pisos'), hasLength(7));
    expect(snapshot.filas('tipos'), hasLength(10));
    expect(snapshot.filas('espacios'), isEmpty);
    expect(snapshot.filas('cubiculos'), isEmpty);
    expect(snapshot.filas('planos'), isEmpty);
  });

  test('conserva relaciones, códigos y alias validados e inmutables', () {
    final snapshot = snapshotPrueba(2);
    final espacio = snapshot.filas('espacios').single;
    expect(espacio['piso_id'], snapshot.filas('pisos').single['id']);
    expect(espacio['codigo'], 'LAB-01');
    expect(espacio['alias'], ['Láser']);
    expect(() => espacio['id'] = 'otro', throwsUnsupportedError);
    expect(
      () => (espacio['alias'] as List<String>).clear(),
      throwsUnsupportedError,
    );
  });

  final cambiosInvalidos = <String, void Function(Map<String, dynamic>)>{
    'esquema desconocido': (d) => d['esquema'] = 2,
    'versión inválida': (d) => d['version'] = 0,
    'publicación parcial': (d) => d['completo'] = false,
    'conjunto omitido': (d) => d.remove('planos'),
    'desajuste de conteo': (d) => d['espacios'].clear(),
    'relación rota': (d) => d['espacios'][0]['piso_id'] = 'no-existe',
    'identidad duplicada': (d) {
      d['edificios'].add(<String, Object?>{...d['edificios'][0]});
      d['conteos']['edificios']++;
    },
    'coordenada inválida': (d) =>
        d['edificios'][0]['coordenadas']['lat'] = 91.0,
    'inventario privado': (d) =>
        d['cubiculos'][0]['nombre_ocupante'] = 'privado',
    'registro inactivo sin filtrar': (d) => d['espacios'][0]['activo'] = false,
  };
  for (final cambio in cambiosInvalidos.entries) {
    test('rechaza ' + cambio.key, () {
      final documento = documentoCatalogo(2);
      cambio.value(documento);
      expect(
        () => SnapshotCatalogo.decodificar(jsonEncode(documento)),
        throwsFormatException,
      );
    });
  }

  test('la fuente acepta una publicación completa por HTTPS', () async {
    final fuente = FuenteCatalogoHttp(
      Uri.parse('https://catalogo.example.test/publicado.json'),
      crearCliente: () => MockClient((solicitud) async {
        expect(solicitud.method, 'GET');
        expect(solicitud.followRedirects, isFalse);
        return http.Response.bytes(
          utf8.encode(jsonEncode(documentoCatalogo(5))),
          200,
        );
      }),
    );
    expect((await fuente.cargar()).version, 5);
  });

  for (final codigo in [206, 302, 503]) {
    test(
      'la fuente rechaza HTTP $codigo aunque el cuerpo sea válido',
      () async {
        final fuente = FuenteCatalogoHttp(
          Uri.parse('https://catalogo.example.test/publicado.json'),
          crearCliente: () => MockClient(
            (_) async =>
                http.Response(jsonEncode(documentoCatalogo(5)), codigo),
          ),
        );
        await expectLater(fuente.cargar(), throwsFormatException);
      },
    );
  }

  test('la fuente detecta un cuerpo truncado', () async {
    final fuente = FuenteCatalogoHttp(
      Uri.parse('https://catalogo.example.test/publicado.json'),
      crearCliente: () => MockClient(
        (_) async => http.Response(
          '{"esquema":1',
          200,
          headers: {'content-length': '100'},
        ),
      ),
    );
    await expectLater(fuente.cargar(), throwsFormatException);
  });

  test('una URL sin HTTPS no se activa', () {
    expect(
      () => FuenteCatalogoHttp(Uri.parse('http://catalogo.example.test')),
      throwsArgumentError,
    );
  });
}
