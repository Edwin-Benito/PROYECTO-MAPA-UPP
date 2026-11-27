import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';

/// Widget simple que representa un marcador de edificio en el mapa.
///
/// Muestra el código del edificio en una insignia circular con los colores
/// institucionales de la UPP.
class MarcadorEdificio extends StatelessWidget {
  /// Edificio que representa este marcador.
  final Edificio edificio;

  /// Callback invocado al presionar el marcador.
  final VoidCallback onPressed;

  const MarcadorEdificio({
    super.key,
    required this.edificio,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '${edificio.nombre}\n${edificio.codigo}',
      child: Material(
        color: moradoUpp,
        borderRadius: BorderRadius.circular(12),
        elevation: 4,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onPressed,
          child: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            child: Text(
              edificio.codigo.isNotEmpty ? edificio.codigo.substring(0, 1) : '?',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
