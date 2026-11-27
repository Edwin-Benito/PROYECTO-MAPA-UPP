import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';

/// Tarjeta contenedora para bloques de información.
///
/// Presenta un encabezado opcional con icono y título, seguido del contenido
/// que reciba como [child]. Mantiene el estilo visual institucional: fondo
/// [superficie], borde sutil y esquinas redondeadas.
class TarjetaInfo extends StatelessWidget {
  const TarjetaInfo({
    required this.child,
    this.titulo,
    this.icono,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  /// Contenido interno de la tarjeta.
  final Widget child;

  /// Título opcional mostrado en el encabezado.
  final String? titulo;

  /// Icono opcional mostrado junto al título.
  final IconData? icono;

  /// Espaciado interno de la tarjeta.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final tieneEncabezado = titulo != null;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A2A1B33),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tieneEncabezado) ...[
            Row(
              children: [
                if (icono != null)
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: doradoUpp.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icono, size: 20, color: doradoUpp),
                  ),
                if (icono != null) const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    titulo!,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: tinta,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: borde),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}
