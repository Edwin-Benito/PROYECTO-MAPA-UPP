import 'dart:convert';

import 'package:potro_mapa/features/catalogo/data/snapshot_catalogo.dart';

/// Datos sintéticos exclusivos de pruebas. Nunca se empaquetan.
Map<String, dynamic> documentoCatalogo(int version) {
  final tablas = <String, List<Map<String, Object?>>>{
    'edificios': [
      {
        'id': 'edificio:PRUEBA',
        'codigo': 'PRUEBA',
        'nombre': 'Edificio de Prueba',
        'alias': ['Anexo'],
        'coordenadas': {'lat': 19.98, 'lng': -98.68},
      },
    ],
    'pisos': [
      {
        'id': 'piso:PRUEBA:1',
        'edificio_id': 'edificio:PRUEBA',
        'numero': 1,
        'nombre': 'Planta baja',
      },
    ],
    'tipos': [
      {
        'id': 'tipo:laboratorio',
        'nombre': 'Laboratorio',
        'categoria': 'laboratorio',
      },
    ],
    'espacios': [
      {
        'id': 'espacio-prueba',
        'piso_id': 'piso:PRUEBA:1',
        'tipo_id': 'tipo:laboratorio',
        'nombre': 'Laboratorio Óptica',
        'codigo': 'LAB-01',
        'alias': ['Láser'],
        'descripcion': 'Información pública',
        'estado': 'disponible',
      },
    ],
    'cubiculos': [
      {
        'id': 'cubiculo-prueba',
        'espacio_id': 'espacio-prueba',
        'numero_cubiculo': 'C-01',
      },
    ],
    'planos': [],
  };
  return {
    'esquema': 1,
    'version': version,
    'completo': true,
    'conteos': tablas.map((tabla, filas) => MapEntry(tabla, filas.length)),
    ...tablas,
  };
}

SnapshotCatalogo snapshotPrueba(int version) =>
    SnapshotCatalogo.decodificar(jsonEncode(documentoCatalogo(version)));
