import 'package:flutter_test/flutter_test.dart';
import 'package:potro_mapa/features/espacio/data/dto/espacio_detalle_dto.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';

void main() {
  group('EspacioDetalleDTO.fromJson con joins anidados', () {
    test('resuelve piso, edificio, tipo y categoría desde los joins', () {
      final dto = EspacioDetalleDTO.fromJson({
        'id': 'esp-001',
        'nombre': 'Aula 201',
        'descripcion': 'Aula con proyector',
        'capacidad': 40,
        'estado_espacio': 'mantenimiento',
        'coordenadas': {
          'tipo': 'poligono',
          'coordenadas': [
            [-98.686510, 19.979044],
            [-98.686594, 19.978848],
            [-98.686011, 19.978637],
          ],
        },
        'pisos': {
          'numero': 2,
          'edificios': {'nombre': 'Edificio de Docencia 1'},
        },
        'tipos_espacio': {'nombre': 'Aula', 'categoria': 'aula'},
      });

      expect(dto.id, 'esp-001');
      expect(dto.nombre, 'Aula 201');
      expect(dto.tipo, 'Aula');
      expect(dto.edificio, 'Edificio de Docencia 1');
      expect(dto.piso, 2);
      expect(dto.descripcion, 'Aula con proyector');
      expect(dto.capacidad, 40);
      expect(dto.estado, 'mantenimiento');
      expect(dto.coordenadas, isNotNull);
      expect(dto.coordenadas!['tipo'], 'poligono');
      expect(
        (dto.coordenadas!['coordenadas'] as List).length,
        3,
      );
      expect(
        (dto.coordenadas!['coordenadas'] as List).first,
        [-98.686510, 19.979044],
      );
    });

    test('convierte el DTO a entidad conservando el polígono', () {
      final dto = EspacioDetalleDTO(
        id: 'esp-002',
        nombre: 'Laboratorio de Redes',
        tipo: 'Laboratorio',
        edificio: 'Edificio de Docencia 2',
        piso: -1,
        capacidad: 25,
        estado: 'disponible',
        coordenadas: const {
          'tipo': 'poligono',
          'coordenadas': [
            [-98.684175, 19.981329],
            [-98.684276, 19.981047],
          ],
        },
      );

      final espacio = dto.toEntity();

      expect(espacio.id, 'esp-002');
      expect(espacio.tipo, 'Laboratorio');
      expect(espacio.edificio, 'Edificio de Docencia 2');
      expect(espacio.piso, -1);
      expect(espacio.capacidad, 25);
      expect(espacio.estado, 'disponible');
      expect(espacio.coordenadas, same(dto.coordenadas));
    });

    test('normaliza capacidad numérica decimal a entero', () {
      final dto = EspacioDetalleDTO.fromJson({
        'id': 'esp-003',
        'nombre': 'Oficina',
        'capacidad': 8.0,
      });

      expect(dto.capacidad, 8);
    });
  });

  group('EspacioDetalleDTO.fromJson con valores nulos o ausentes', () {
    test('aplica valores por defecto y deja opcionales en null', () {
      final dto = EspacioDetalleDTO.fromJson({
        'id': 'esp-004',
        'nombre': 'Espacio sin datos',
      });

      expect(dto.id, 'esp-004');
      expect(dto.nombre, 'Espacio sin datos');
      expect(dto.tipo, '');
      expect(dto.edificio, '');
      expect(dto.piso, isNull);
      expect(dto.descripcion, isNull);
      expect(dto.capacidad, isNull);
      expect(dto.accesos, isNull);
      expect(dto.estado, 'disponible');
      expect(dto.coordenadas, isNull);
    });

    test('usa coordenadas nulas cuando el campo viene explícito en null', () {
      final dto = EspacioDetalleDTO.fromJson({
        'id': 'esp-005',
        'nombre': 'Sanitario',
        'coordenadas': null,
        'pisos': null,
        'tipos_espacio': null,
      });

      expect(dto.coordenadas, isNull);
      expect(dto.piso, isNull);
      expect(dto.tipo, '');
      expect(dto.edificio, '');
    });

    test('acepta campos planos cuando no hay joins', () {
      final dto = EspacioDetalleDTO.fromJson({
        'id': 'esp-006',
        'nombre': 'Oficina de Servicios Escolares',
        'tipo': 'Oficina',
        'edificio': 'Edificio Central',
        'piso': 3,
        'estado': 'activo',
      });

      expect(dto.tipo, 'Oficina');
      expect(dto.edificio, 'Edificio Central');
      expect(dto.piso, 3);
      expect(dto.estado, 'activo');
    });

    test('los joins tienen prioridad sobre los campos planos', () {
      final dto = EspacioDetalleDTO.fromJson({
        'id': 'esp-007',
        'nombre': 'Aula híbrida',
        'tipo': 'Valor plano',
        'edificio': 'Valor plano',
        'piso': 99,
        'estado': 'ocupado',
        'pisos': {
          'numero': 1,
          'edificios': {'nombre': 'Biblioteca'},
        },
        'tipos_espacio': {'nombre': 'Aula', 'categoria': 'aula'},
      });

      expect(dto.tipo, 'Aula');
      expect(dto.edificio, 'Biblioteca');
      expect(dto.piso, 1);
    });
  });

  group('EspacioDetalleDTO.toJson', () {
    test('serializa todos los campos del detalle', () {
      const dto = EspacioDetalleDTO(
        id: 'esp-008',
        nombre: 'Biblioteca Central',
        tipo: 'Biblioteca',
        edificio: 'Biblioteca',
        piso: 1,
        descripcion: 'Sala de lectura',
        capacidad: 60,
        accesos: 'Entrada principal',
        estado: 'disponible',
        coordenadas: {'lat': 19.980299, 'lng': -98.683763},
      );

      final json = dto.toJson();

      expect(json['id'], 'esp-008');
      expect(json['tipo'], 'Biblioteca');
      expect(json['edificio'], 'Biblioteca');
      expect(json['piso'], 1);
      expect(json['descripcion'], 'Sala de lectura');
      expect(json['capacidad'], 60);
      expect(json['accesos'], 'Entrada principal');
      expect(json['estado'], 'disponible');
      expect(json['coordenadas'], {
        'lat': 19.980299,
        'lng': -98.683763,
      });
    });

    test('mantiene null en opcionales no informados', () {
      const dto = EspacioDetalleDTO(
        id: 'esp-009',
        nombre: 'Espacio mínimo',
        tipo: '',
        edificio: '',
        estado: 'disponible',
      );

      final json = dto.toJson();

      expect(json['piso'], isNull);
      expect(json['descripcion'], isNull);
      expect(json['capacidad'], isNull);
      expect(json['accesos'], isNull);
      expect(json['coordenadas'], isNull);
    });
  });

  group('EspacioDetalleDTO.toEntity', () {
    test('produce una entidad con los mismos datos', () {
      const dto = EspacioDetalleDTO(
        id: 'esp-010',
        nombre: 'Cafetería',
        tipo: 'Cafetería',
        edificio: 'Edificio de Docencia 2',
        piso: 1,
        capacidad: 30,
        estado: 'disponible',
      );

      final EspacioDetalle entidad = dto.toEntity();

      expect(entidad, isA<EspacioDetalle>());
      expect(entidad.id, 'esp-010');
      expect(entidad.piso, 1);
      expect(entidad.estado, 'disponible');
    });
  });
}
