import 'dart:async';

import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';

/// Campo de texto para buscar espacios.
///
/// Aplica un pequeño retardo (350 ms) antes de notificar cada cambio, para no
/// lanzar una consulta por cada tecla. El botón de limpiar restablece el texto
/// y notifica una búsqueda vacía.
class BuscadorTexto extends StatefulWidget {
  /// Se invoca con el texto ya "debounced" cada vez que el usuario escribe.
  final ValueChanged<String> onChanged;

  /// Se invoca al pulsar la acción de búsqueda del teclado.
  final ValueChanged<String>? onSubmitted;

  /// Retardo del debounce.
  final Duration retardo;

  const BuscadorTexto({
    super.key,
    required this.onChanged,
    this.onSubmitted,
    this.retardo = const Duration(milliseconds: 350),
  });

  @override
  State<BuscadorTexto> createState() => _BuscadorTextoState();
}

class _BuscadorTextoState extends State<BuscadorTexto> {
  final _controlador = TextEditingController();
  Timer? _temporizador;

  @override
  void dispose() {
    _temporizador?.cancel();
    _controlador.dispose();
    super.dispose();
  }

  void _programarBusqueda(String texto) {
    _temporizador?.cancel();
    _temporizador = Timer(widget.retardo, () {
      if (!mounted) return;
      widget.onChanged(texto.trim());
    });
  }

  void _enviar(String texto) {
    _temporizador?.cancel();
    widget.onSubmitted?.call(texto.trim());
  }

  void _limpiar() {
    _temporizador?.cancel();
    _controlador.clear();
    setState(() {});
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final tieneTexto = _controlador.text.isNotEmpty;

    return TextField(
      controller: _controlador,
      textInputAction: TextInputAction.search,
      onChanged: (texto) {
        setState(() {});
        _programarBusqueda(texto);
      },
      onSubmitted: _enviar,
      decoration: InputDecoration(
        hintText: 'Buscar aulas, laboratorios, biblioteca…',
        prefixIcon: const Icon(Icons.search, color: gris),
        suffixIcon: tieneTexto
            ? IconButton(
                tooltip: 'Limpiar búsqueda',
                icon: const Icon(Icons.close, color: gris),
                onPressed: _limpiar,
              )
            : null,
      ),
    );
  }
}
