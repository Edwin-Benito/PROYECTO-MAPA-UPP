import 'package:flutter/material.dart';

/// Paleta institucional de la Universidad Politécnica de Pachuca (UPP).
///
/// - morado-upp: #49176D  (primario)
/// - dorado-upp: #AC7E3E  (acento secundario)
/// - tinta:      #2A1B33  (texto principal)
/// - gris:       #6B6570  (texto secundario)
/// - borde:      #E3DEE8  (bordes y divisores)
/// - superficie: #F8F7F9  (tarjetas, elevaciones)
/// - fondo:      #FFFFFF  (fondo base)
/// - alerta:     #D58021  (advertencias)
/// - error:      #B3261E  (errores)
const Color moradoUpp = Color(0xFF49176D);
const Color doradoUpp = Color(0xFFAC7E3E);
const Color tinta = Color(0xFF2A1B33);
const Color gris = Color(0xFF6B6570);
const Color borde = Color(0xFFE3DEE8);
const Color superficie = Color(0xFFF8F7F9);
const Color fondo = Color(0xFFFFFFFF);
const Color alerta = Color(0xFFD58021);
const Color error = Color(0xFFB3261E);

/// Tema Material 3 de la aplicación con la paleta institucional UPP.
ThemeData get appTheme {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: moradoUpp,
      onPrimary: fondo,
      secondary: doradoUpp,
      onSecondary: fondo,
      surface: superficie,
      onSurface: tinta,
      error: error,
      onError: fondo,
    ),
    scaffoldBackgroundColor: fondo,
    cardColor: superficie,
    dividerColor: borde,
    hintColor: gris,
    textTheme: const TextTheme(
      displayLarge: TextStyle(
        color: tinta,
        fontWeight: FontWeight.bold,
      ),
      titleLarge: TextStyle(
        color: tinta,
        fontWeight: FontWeight.w600,
      ),
      bodyLarge: TextStyle(
        color: tinta,
      ),
      bodyMedium: TextStyle(
        color: gris,
      ),
      labelLarge: TextStyle(
        color: tinta,
        fontWeight: FontWeight.w600,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: moradoUpp,
        side: const BorderSide(color: moradoUpp),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: superficie,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borde),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: borde),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: moradoUpp, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: error),
      ),
    ),
  );
}
