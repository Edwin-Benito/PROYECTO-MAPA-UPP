import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:potro_mapa/core/errores/failure.dart';
import 'package:potro_mapa/core/errores/mensajes_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('mensajeAmigableError con errores de PostgREST', () {
    test('traduce PGRST106 a un mensaje sobre esquemas no expuestos', () {
      final mensaje = mensajeAmigableError(
        const PostgrestException(
          message: 'Invalid schema: catalogo',
          code: 'PGRST106',
        ),
      );

      expect(mensaje, contains('no expone los esquemas catalogo y navegacion'));
      expect(mensaje, contains('docs/exponer-esquemas.sql'));
      expect(mensaje, contains('SQL Editor'));
    });

    test('traduce el texto PGRST106 aunque venga dentro de otro error', () {
      final mensaje = mensajeAmigableError(
        'PostgrestException(message: Invalid schema: catalogo, '
        'code: PGRST106, details: null)',
      );

      expect(mensaje, contains('no expone los esquemas catalogo y navegacion'));
    });

    test('traduce un error de permisos de PostgREST', () {
      final mensaje = mensajeAmigableError(
        const PostgrestException(
          message: 'permission denied for table edificios',
          code: '42501',
        ),
      );

      expect(mensaje, contains('permisos'));
      expect(mensaje, contains('RLS'));
    });

    test('usa un mensaje genérico de base de datos para otros códigos', () {
      final mensaje = mensajeAmigableError(
        const PostgrestException(
          message: 'algo salió mal',
          code: 'XX000',
        ),
      );

      expect(
        mensaje,
        'No se pudo consultar la base de datos. Intenta de nuevo en unos '
        'segundos.',
      );
    });
  });

  group('mensajeAmigableError con errores de red', () {
    test('traduce SocketException a un mensaje de sin conexión', () {
      final mensaje = mensajeAmigableError(
        const SocketException('Failed host lookup: proyecto.supabase.co'),
      );

      expect(mensaje, 'Sin conexión a internet. Verifica tu red e intenta de nuevo.');
    });

    test('traduce Failed host lookup en texto plano', () {
      final mensaje = mensajeAmigableError(
        Exception('Failed host lookup: ejemplo.com'),
      );

      expect(mensaje, contains('Sin conexión a internet'));
    });

    test('traduce TimeoutException a un mensaje de espera', () {
      final mensaje = mensajeAmigableError(
        TimeoutException('La consulta tardó demasiado'),
      );

      expect(mensaje, 'La operación tardó demasiado. Intenta de nuevo.');
    });
  });

  group('mensajeAmigableError con otros errores', () {
    test('traduce un error genérico a un mensaje en español', () {
      final mensaje = mensajeAmigableError(
        StateError('algo inesperado'),
      );

      expect(
        mensaje,
        'Ocurrió un error inesperado. Intenta de nuevo.',
      );
    });

    test('extrae el mensaje legible de un Failure', () {
      final mensaje = mensajeAmigableError(
        const Failure(
          message: 'No se pudieron cargar los edificios',
          code: 'SERVER_ERROR',
        ),
      );

      expect(mensaje, 'No se pudieron cargar los edificios');
    });

    test('no devuelve detalles técnicos del error original', () {
      final mensaje = mensajeAmigableError(
        Exception('stacktrace interno con credenciales'),
      );

      expect(mensaje, isNot(contains('credenciales')));
      expect(mensaje, contains('error inesperado'));
    });
  });
}
