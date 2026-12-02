import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';

/// Categorías válidas de `catalogo.tipos_espacio.categoria`.
///
/// Las claves coinciden exactamente con el CHECK de la base de datos:
/// sin acentos y en minúsculas.
const List<String> kCategoriasEspacio = [
  'aula',
  'laboratorio',
  'biblioteca',
  'cafeteria',
  'sanitario',
  'oficina',
];

/// Categorías adicionales contempladas por el SRS o el SQL de ampliación.
const List<String> kCategoriasBusqueda = [
  'edificio',
  ...kCategoriasEspacio,
  'enfermeria',
  'coordinacion',
  'auditorio',
  'sala_conferencias',
  'tienda',
  'cubiculo',
];

/// Normaliza una categoría para compararla con las claves de la base.
String normalizarCategoria(String categoria) => categoria.trim().toLowerCase();

/// Devuelve una etiqueta legible en español para [categoria].
String etiquetaCategoria(String categoria) {
  switch (normalizarCategoria(categoria)) {
    case 'aula':
      return 'Aula';
    case 'laboratorio':
      return 'Laboratorio';
    case 'biblioteca':
      return 'Biblioteca';
    case 'cafeteria':
    case 'cafetería':
      return 'Cafetería';
    case 'sanitario':
      return 'Sanitario';
    case 'oficina':
      return 'Oficina';
    case 'cubiculo':
      return 'Cubículo';
    case 'enfermeria':
      return 'Enfermería';
    case 'coordinacion':
      return 'Coordinación';
    case 'sala_conferencias':
      return 'Sala de conferencias';
    case 'edificio':
      return 'Edificio';
    case '':
      return 'Sin categoría';
    default:
      final texto = categoria.trim();
      return texto[0].toUpperCase() + texto.substring(1);
  }
}

/// Icono representativo de [categoria].
IconData iconoCategoria(String categoria) {
  switch (normalizarCategoria(categoria)) {
    case 'aula':
      return Icons.school;
    case 'laboratorio':
      return Icons.science;
    case 'biblioteca':
      return Icons.library_books;
    case 'cafeteria':
    case 'cafetería':
      return Icons.local_cafe;
    case 'sanitario':
      return Icons.wc;
    case 'oficina':
      return Icons.business;
    case 'cubiculo':
      return Icons.person_outline;
    case 'edificio':
      return Icons.apartment_outlined;
    default:
      return Icons.room;
  }
}

/// Color representativo de [categoria], dentro de la paleta UPP.
Color colorCategoria(String categoria) {
  switch (normalizarCategoria(categoria)) {
    case 'aula':
      return moradoUpp;
    case 'laboratorio':
      return doradoUpp;
    case 'biblioteca':
      return moradoUpp;
    case 'cafeteria':
    case 'cafetería':
      return alerta;
    case 'sanitario':
      return gris;
    case 'oficina':
      return tinta;
    default:
      return moradoUpp;
  }
}

/// Etiqueta legible para el número de nivel de un piso.
///
/// En el campus DOC-2 usa -1 para el Sótano, 1 para Planta Baja/Intermedia y
/// 2 en adelante para los pisos superiores.
String etiquetaNivel(int? numero) {
  if (numero == null) return '—';
  if (numero < 1) return 'Sótano';
  if (numero == 1) return 'Planta Baja';
  return 'Piso $numero';
}

/// Etiqueta legible para `catalogo.estado_espacio`.
String etiquetaEstadoEspacio(String estado) {
  switch (estado.trim().toLowerCase()) {
    case 'disponible':
      return 'Disponible';
    case 'ocupado':
      return 'Ocupado';
    case 'mantenimiento':
      return 'En mantenimiento';
    case 'cerrado':
      return 'Cerrado';
    case 'reservado':
      return 'Reservado';
    default:
      final texto = estado.trim();
      if (texto.isEmpty) return 'Sin estado';
      return texto[0].toUpperCase() + texto.substring(1);
  }
}

/// Color de fondo/acento para un estado de espacio.
Color colorEstadoEspacio(String estado) {
  switch (estado.trim().toLowerCase()) {
    case 'disponible':
      return const Color(0xFF2E7D32);
    case 'ocupado':
      return alerta;
    case 'mantenimiento':
      return doradoUpp;
    case 'cerrado':
      return error;
    case 'reservado':
      return moradoUpp;
    default:
      return gris;
  }
}
