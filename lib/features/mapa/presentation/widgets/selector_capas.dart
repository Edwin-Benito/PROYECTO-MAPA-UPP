import 'package:flutter/material.dart';

import 'estilos_mapa.dart';

class SelectorCapas extends StatelessWidget {
  const SelectorCapas({super.key, required this.seleccionado});

  final EstiloMapa seleccionado;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: ListView(
      shrinkWrap: true,
      children: [
        const ListTile(title: Text('Estilo del mapa')),
        for (final estilo in EstiloMapa.values)
          ListTile(
            leading: Icon(estilo.icono),
            title: Text(estilo.nombre),
            selected: estilo == seleccionado,
            trailing: estilo == seleccionado ? const Icon(Icons.check) : null,
            onTap: () => Navigator.pop(context, estilo),
          ),
      ],
    ),
  );
}
