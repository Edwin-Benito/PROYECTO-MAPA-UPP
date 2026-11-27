import 'package:flutter_test/flutter_test.dart';
import 'package:potro_mapa/features/mapa/data/dto/edificio_dto.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';

void main() {
  group('EdificioDTO.fromJson', () {
    test('parsea todos los campos del JSON de Supabase', () {
      final dto = EdificioDTO.fromJson({
        'id': 'edif-001',
        'nombre': 'Edificio de Docencia 1',
        'codigo': 'DOC-1',
        'coordenadas': {
          'lat': 19.978834,
          'lng': -98.686249,
          'tipo': 'edificio',
        },
        'activo': true,
      });

      expect(dto.id, 'edif-001');
      expect(dto.nombre, 'Edificio de Docencia 1');
      expect(dto.codigo, 'DOC-1');
      expect(dto.coordenadas, isNotNull);
      expect(dto.coordenadas!['lat'], 19.978834);
      expect(dto.coordenadas!['lng'], -98.686249);
      expect(dto.coordenadas!['tipo'], 'edificio');
      expect(dto.activo, isTrue);
    });

    test('acepta coordenadas nulas', () {
      final dto = EdificioDTO.fromJson({
        'id': 'edif-002',
        'nombre': 'Edificio sin georreferenciar',
        'codigo': 'SIN-GEO',
        'coordenadas': null,
      });

      expect(dto.coordenadas, isNull);
    });

    test('usa activo = true cuando el campo no viene en el JSON', () {
      final dto = EdificioDTO.fromJson({
        'id': 'edif-003',
        'nombre': 'Biblioteca',
        'codigo': 'BIB-01',
      });

      expect(dto.coordenadas, isNull);
      expect(dto.activo, isTrue);
    });
  });

  group('EdificioDTO.toEntity', () {
    test('convierte el DTO a la entidad de dominio conservando datos', () {
      final coordenadas = <String, dynamic>{
        'lat': 19.980299,
        'lng': -98.683763,
      };
      final dto = EdificioDTO(
        id: 'edif-004',
        nombre: 'Biblioteca',
        codigo: 'BIB-01',
        coordenadas: coordenadas,
      );

      final edificio = dto.toEntity();

      expect(edificio.id, 'edif-004');
      expect(edificio.nombre, 'Biblioteca');
      expect(edificio.codigo, 'BIB-01');
      expect(edificio.coordenadas, same(coordenadas));
      expect(edificio.activo, isTrue);
    });

    test('conserva coordenadas nulas al convertir a entidad', () {
      const dto = EdificioDTO(
        id: 'edif-005',
        nombre: 'Edificio en obra',
        codigo: 'OBRA-01',
        activo: false,
      );

      final edificio = dto.toEntity();

      expect(edificio.coordenadas, isNull);
      expect(edificio.activo, isFalse);
    });
  });

  group('EdificioDTO.fromEntity', () {
    test('crea el DTO a partir de una entidad', () {
      const edificio = Edificio(
        id: 'edif-006',
        nombre: 'Edificio de Docencia 2',
        codigo: 'DOC-2',
        coordenadas: {'lat': 19.981107, 'lng': -98.683966},
        activo: true,
      );

      final dto = EdificioDTO.fromEntity(edificio);

      expect(dto.id, edificio.id);
      expect(dto.nombre, edificio.nombre);
      expect(dto.codigo, edificio.codigo);
      expect(dto.coordenadas, same(edificio.coordenadas));
      expect(dto.activo, edificio.activo);
      expect(dto.toEntity(), edificio);
    });

    test('conserva coordenadas nulas en el DTO generado', () {
      const edificio = Edificio(
        id: 'edif-007',
        nombre: 'Sin ubicación',
        codigo: 'SIN-UBI',
      );

      final dto = EdificioDTO.fromEntity(edificio);

      expect(dto.coordenadas, isNull);
      expect(dto.toJson()['coordenadas'], isNull);
    });
  });

  group('EdificioDTO.toJson', () {
    test('serializa los campos con las claves de la tabla', () {
      const dto = EdificioDTO(
        id: 'edif-008',
        nombre: 'Cafetería',
        codigo: 'CAF-01',
        coordenadas: {'lat': 19.98, 'lng': -98.68},
        activo: false,
      );

      final json = dto.toJson();

      expect(json['id'], 'edif-008');
      expect(json['nombre'], 'Cafetería');
      expect(json['codigo'], 'CAF-01');
      expect(json['coordenadas'], {'lat': 19.98, 'lng': -98.68});
      expect(json['activo'], isFalse);
    });
  });
}
