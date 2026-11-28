import 'package:flutter/material.dart';

import '../../../../core/tema/tema.dart';
import '../../../../core/tema/tema_mapa.dart';

class ControlesMapa extends StatelessWidget {
  const ControlesMapa({
    super.key,
    required this.acercar,
    required this.alejar,
    required this.centrar,
    this.ubicar,
    this.ubicando = false,
    this.mostrarUbicacion = true,
    this.margenSuperior = 10,
    this.margenInferior = 0,
    this.margenLateral = 0,
    this.etiquetaCentrar = 'Centrar campus',
  });

  final VoidCallback acercar;
  final VoidCallback alejar;
  final VoidCallback centrar;
  final VoidCallback? ubicar;
  final bool ubicando, mostrarUbicacion;
  final double margenSuperior, margenInferior, margenLateral;
  final String etiquetaCentrar;

  @override
  Widget build(BuildContext context) {
    final botones = [
      if (mostrarUbicacion)
        IconButton(
          onPressed: ubicar,
          tooltip: ubicando ? 'Obteniendo ubicación' : 'Mi ubicación actual',
          icon: ubicando
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.my_location),
        ),
      IconButton(
        onPressed: acercar,
        tooltip: 'Acercar',
        icon: const Icon(Icons.add),
      ),
      IconButton(
        onPressed: alejar,
        tooltip: 'Alejar',
        icon: const Icon(Icons.remove),
      ),
      IconButton(
        onPressed: centrar,
        tooltip: etiquetaCentrar,
        icon: const Icon(Icons.center_focus_strong),
      ),
    ];

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, espacio) {
          final altoLibre = espacio.maxHeight - margenInferior;
          final anchoLibre = espacio.maxWidth - margenLateral;
          if (altoLibre < TemaMapa.toque + 8 ||
              anchoLibre < TemaMapa.toque + 8) {
            return const SizedBox.shrink();
          }
          final horizontal =
              margenLateral == 0 &&
              margenInferior == 0 &&
              altoLibre <
                  margenSuperior + TemaMapa.toque * botones.length + 8 &&
              anchoLibre >= 226;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              TemaMapa.espacio,
              margenSuperior,
              margenLateral + TemaMapa.espacio,
              margenInferior,
            ),
            child: Align(
              alignment: Alignment.topRight,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  boxShadow: [TemaMapa.sombra],
                  borderRadius: TemaMapa.forma,
                ),
                child: Material(
                  color: fondo,
                  shape: TemaMapa.contorno(),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    scrollDirection: horizontal
                        ? Axis.horizontal
                        : Axis.vertical,
                    child: Flex(
                      direction: horizontal ? Axis.horizontal : Axis.vertical,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final boton in botones)
                          SizedBox.square(
                            dimension: TemaMapa.toque,
                            child: boton,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
