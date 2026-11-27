import 'package:flutter_test/flutter_test.dart';
import 'package:potro_mapa/features/busqueda/data/dto/resultado_busqueda_dto.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';

void main() {
  group('ResultadoBusquedaDTO.fromJson con joins anidados', () {
    test('resuelve edificio, piso, tipo y categoría desde los joins', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-001',
        'nombre': 'Biblioteca Central',
        'distancia': 12.5,
        'pisos': {
          'numero': 1,
          'edificios': {'nombre': 'Biblioteca'},
        },
        'tipos_espacio': {'nombre': 'Biblioteca', 'categoria': 'biblioteca'},
      });

      expect(dto.id, 'esp-001');
      expect(dto.nombre, 'Biblioteca Central');
      expect(dto.tipo, 'Biblioteca');
      expect(dto.edificio, 'Biblioteca');
      expect(dto.piso, 1);
      expect(dto.categoria, 'biblioteca');
      expect(dto.distancia, 12.5);
    });

    test('convierte una distancia entera a double', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-002',
        'nombre': 'Aula 101',
        'distancia': 30,
      });

      expect(dto.distancia, 30.0);
      expect(dto.distancia, isA<double>());
    });

    test('acepta distancia nula', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-003',
        'nombre': 'Laboratorio',
        'distancia': null,
        'pisos': {
          'numero': -1,
          'edificios': {'nombre': 'Edificio de Docencia 2'},
        },
        'tipos_espacio': {
          'nombre': 'Laboratorio',
          'categoria': 'laboratorio',
        },
      });

      expect(dto.distancia, isNull);
      expect(dto.piso, -1);
    });

    test('acepta distancia ausente en el JSON', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-004',
        'nombre': 'Sanitario',
      });

      expect(dto.distancia, isNull);
    });
  });

  group('ResultadoBusquedaDTO.fromJson con valores nulos o planos', () {
    test('aplica valores por defecto cuando faltan campos', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-005',
        'nombre': 'Espacio mínimo',
      });

      expect(dto.tipo, '');
      expect(dto.edificio, '');
      expect(dto.piso, isNull);
      expect(dto.categoria, '');
      expect(dto.distancia, isNull);
    });

    test('acepta campos planos cuando no hay joins', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-006',
        'nombre': 'Cafetería del campus',
        'tipo': 'Cafetería',
        'edificio': 'Edificio de Docencia 1',
        'piso': 2,
        'categoria': 'cafeteria',
        'distancia': 8.25,
      });

      expect(dto.tipo, 'Cafetería');
      expect(dto.edificio, 'Edificio de Docencia 1');
      expect(dto.piso, 2);
      expect(dto.categoria, 'cafeteria');
      expect(dto.distancia, 8.25);
    });

    test('los joins tienen prioridad sobre los campos planos', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-007',
        'nombre': 'Oficina',
        'tipo': 'Plano',
        'edificio': 'Plano',
        'piso': 99,
        'categoria': 'plano',
        'pisos': {
          'numero': 1,
          'edificios': {'nombre': 'Biblioteca'},
        },
        'tipos_espacio': {'nombre': 'Oficina', 'categoria': 'oficina'},
      });

      expect(dto.tipo, 'Oficina');
      expect(dto.edificio, 'Biblioteca');
      expect(dto.piso, 1);
      expect(dto.categoria, 'oficina');
    });

    test('soporta edificio ausente dentro de pisos', () {
      final dto = ResultadoBusquedaDTO.fromJson({
        'id': 'esp-008',
        'nombre': 'Aula sin edificio',
        'pisos': {'numero': 1},
        'tipos_espacio': {'nombre': 'Aula', 'categoria': 'aula'},
      });

      expect(dto.piso, 1);
      expect(dto.edificio, '');
      expect(dto.tipo, 'Aula');
    });
  });

  group('ResultadoBusquedaDTO.toJson', () {
    test('serializa todos los campos', () {
      const dto = ResultadoBusquedaDTO(
        id: 'esp-009',
        nombre: 'Aula 201',
        tipo: 'Aula',
        edificio: 'Edificio de Docencia 1',
        piso: 2,
        categoria: 'aula',
        distancia: 15.0,
      );

      final json = dto.toJson();

      expect(json['id'], 'esp-009');
      expect(json['nombre'], 'Aula 201');
      expect(json['tipo'], 'Aula');
      expect(json['edificio'], 'Edificio de Docencia 1');
      expect(json['piso'], 2);
      expect(json['categoria'], 'aula');
      expect(json['distancia'], 15.0);
    });

    test('mantiene null en piso y distancia', () {
      const dto = ResultadoBusquedaDTO(
        id: 'esp-010',
        nombre: 'Espacio mínimo',
        tipo: '',
        edificio: '',
        categoria: '',
      );

      final json = dto.toJson();

      expect(json['piso'], isNull);
      expect(json['distancia'], isNull);
    });
  });

  group('ResultadoBusqueda.fromDto', () {
    test('mapea el JSON del DTO con distancia nula sin lanzar', () {
      const dto = ResultadoBusquedaDTO(
        id: 'esp-011',
        nombre: 'Sala de Lectura',
        tipo: 'Biblioteca',
        edificio: 'Biblioteca',
        piso: 1,
        categoria: 'biblioteca',
      );

      final entidad = ResultadoBusqueda.fromDto(dto.toJson());

      expect(entidad.id, 'esp-011');
      expect(entidad.nombre, 'Sala de Lectura');
      expect(entidad.tipo, 'Biblioteca');
      expect(entidad.edificio, 'Biblioteca');
      expect(entidad.piso, 1);
      expect(entidad.categoria, 'biblioteca');
      expect(entidad.distancia, isNull);
    });

    test('convierte una distancia numérica a double', () {
      const dto = ResultadoBusquedaDTO(
        id: 'esp-012',
        nombre: 'Cafetería Central',
        tipo: 'Cafetería',
        edificio: 'Edificio de Docencia 2',
        piso: 1,
        categoria: 'cafeteria',
        distancia: 42,
      );

      final entidad = ResultadoBusqueda.fromDto(dto.toJson());

      expect(entidad.distancia, 42.0);
    });
  });
}
