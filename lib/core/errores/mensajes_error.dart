import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Traduce errores técnicos (Supabase/PostgREST, red, timeouts) a mensajes
/// claros en español para mostrarlos en la interfaz.
///
/// Centralizar esta traducción evita filtrar detalles internos al usuario y
/// mantiene un mismo tono en todas las pantallas.
String mensajeAmigableError(Object error) {
  final texto = error.toString();

  // PostgREST: esquema no expuesto en Supabase (Settings > API).
  if (error is PostgrestException || texto.contains('PostgrestException')) {
    if (texto.contains('PGRST106') || texto.contains('Invalid schema')) {
      return 'La base de datos todavía no expone los esquemas catalogo y '
          'navegacion. Ejecuta docs/exponer-esquemas.sql en el SQL Editor '
          'de Supabase y vuelve a intentarlo.';
    }
    if (texto.contains('permission denied') || texto.contains('42501')) {
      return 'La base de datos rechazó la consulta por permisos. Revisa las '
          'políticas RLS y los GRANT del catálogo.';
    }
    return 'No se pudo consultar la base de datos. Intenta de nuevo en unos '
        'segundos.';
  }

  // Errores de red / DNS.
  if (error is SocketException ||
      texto.contains('SocketException') ||
      texto.contains('Failed host lookup')) {
    return 'Sin conexión a internet. Verifica tu red e intenta de nuevo.';
  }

  // Timeouts.
  if (error is TimeoutException || texto.contains('TimeoutException')) {
    return 'La operación tardó demasiado. Intenta de nuevo.';
  }

  // Errores de dominio ya traducidos.
  if (texto.contains('Failure(')) {
    final inicio = texto.indexOf('message: ');
    if (inicio != -1) {
      var resto = texto.substring(inicio + 'message: '.length);
      final finCodigo = resto.indexOf(', code:');
      if (finCodigo != -1) resto = resto.substring(0, finCodigo);
      if (resto.endsWith(')')) {
        resto = resto.substring(0, resto.length - 1);
      }
      return resto.trim();
    }
  }

  return 'Ocurrió un error inesperado. Intenta de nuevo.';
}
