import 'package:flutter/material.dart';

class ControlesMapa extends StatelessWidget {
  const ControlesMapa({
    super.key,
    required this.acercar,
    required this.alejar,
    required this.centrar,
  });

  final VoidCallback acercar;
  final VoidCallback alejar;
  final VoidCallback centrar;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 48,
      right: 12,
      child: Card(
        child: Column(
          children: [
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
          ],
        ),
      ),
    );
  }
}
