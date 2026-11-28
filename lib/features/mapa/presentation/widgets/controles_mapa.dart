import 'package:flutter/material.dart';

class ControlesMapa extends StatelessWidget {
  const ControlesMapa({
    super.key,
    required this.acercar,
    required this.alejar,
    required this.centrar,
    this.ubicar,
  });

  final VoidCallback acercar;
  final VoidCallback alejar;
  final VoidCallback centrar;
  final VoidCallback? ubicar;

  @override
  Widget build(BuildContext context) {
    final botones = [
      IconButton(
        onPressed: ubicar,
        tooltip: 'Mi ubicación actual',
        icon: const Icon(Icons.my_location),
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
        tooltip: 'Centrar campus',
        icon: const Icon(Icons.center_focus_strong),
      ),
    ];

    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, espacio) {
          final horizontal = espacio.maxHeight < 215 && espacio.maxWidth >= 226;
          return Padding(
            padding: const EdgeInsets.fromLTRB(8, 10, 12, 0),
            child: Align(
              alignment: horizontal
                  ? Alignment.bottomCenter
                  : Alignment.topRight,
              child: Card(
                child: SingleChildScrollView(
                  scrollDirection: horizontal ? Axis.horizontal : Axis.vertical,
                  child: Flex(
                    direction: horizontal ? Axis.horizontal : Axis.vertical,
                    mainAxisSize: MainAxisSize.min,
                    children: botones,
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
