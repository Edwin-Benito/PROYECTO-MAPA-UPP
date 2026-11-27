import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/features/mapa/domain/entities/edificio.dart';

/// Pin de un edificio sobre el mapa.
///
/// Muestra el código del edificio en una insignia circular. El edificio
/// seleccionado se resalta en dorado y con mayor tamaño.
class PinEdificio extends StatelessWidget {
  final Edificio edificio;
  final bool seleccionado;
  final VoidCallback onTap;

  const PinEdificio({
    super.key,
    required this.edificio,
    required this.onTap,
    this.seleccionado = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = seleccionado ? doradoUpp : moradoUpp;
    final tamano = seleccionado ? 46.0 : 40.0;

    return Semantics(
      button: true,
      label: '${edificio.nombre}, código ${edificio.codigo}',
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: tamano,
              height: tamano,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: fondo, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                _iniciales(edificio.codigo),
                style: const TextStyle(
                  color: fondo,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            // Pequeña "punta" que ancla el pin al punto geográfico.
            CustomPaint(
              size: const Size(10, 7),
              painter: _PuntaPainter(color: color),
            ),
          ],
        ),
      ),
    );
  }

  /// Etiqueta corta y distinguible a partir del código del edificio.
  /// Ejemplos: "DOC-1" -> "D1", "DOC-2" -> "D2", "BIB-01" -> "BIB".
  String _iniciales(String codigo) {
    final limpio = codigo.trim().toUpperCase();
    if (limpio.isEmpty) return '?';

    final doc = RegExp(r'^DOC[-\s]?(\d+)$').firstMatch(limpio);
    if (doc != null) return 'D${doc.group(1)}';

    if (limpio.startsWith('BIB')) return 'BIB';
    if (limpio.startsWith('CAMPUS')) return 'UPP';

    final alfanumerico = limpio.replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (alfanumerico.isEmpty) return '?';
    if (alfanumerico.length <= 3) return alfanumerico;
    return alfanumerico.substring(0, 3);
  }
}

class _PuntaPainter extends CustomPainter {
  final Color color;

  const _PuntaPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final camino = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(camino, paint);
  }

  @override
  bool shouldRepaint(covariant _PuntaPainter oldDelegate) =>
      oldDelegate.color != color;
}
