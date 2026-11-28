import 'package:flutter/material.dart';

import 'tema.dart';

/// Tokens compartidos por los controles, la hoja y el catálogo del mapa.
abstract final class TemaMapa {
  static const espacio = 8.0;
  static const margen = 16.0;
  static const separacion = 12.0;
  static const seccion = 20.0;
  static const toque = 48.0;
  static const radio = 18.0;
  static const forma = BorderRadius.all(Radius.circular(radio));
  static const bordeHoja = BorderRadius.vertical(top: Radius.circular(24));
  static const acentoSuave = Color(0xFFF8F0E4);
  static const origenRuta = Color(0xFF146755);
  static const duracion = Duration(milliseconds: 220);
  static const moradoSuave = Color(0xFFF2EAF7);
  static const sombra = BoxShadow(
    color: Color(0x222A1B33),
    blurRadius: 18,
    offset: Offset(0, 5),
  );

  static Duration transicion(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duracion;

  static ShapeBorder contorno({bool seleccionado = false}) =>
      RoundedRectangleBorder(
        borderRadius: forma,
        side: BorderSide(color: seleccionado ? moradoUpp : borde),
      );

  static ButtonStyle accion({required bool principal}) =>
      FilledButton.styleFrom(
        minimumSize: const Size(toque, toque),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.padded,
        padding: const EdgeInsets.symmetric(
          horizontal: margen,
          vertical: espacio,
        ),
        shape: const RoundedRectangleBorder(borderRadius: forma),
        backgroundColor: principal ? moradoUpp : fondo,
        foregroundColor: principal ? fondo : moradoUpp,
        side: BorderSide(color: principal ? moradoUpp : borde),
      );
}
