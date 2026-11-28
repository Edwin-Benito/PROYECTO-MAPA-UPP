import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/tema/tema.dart';
import '../../../../core/tema/tema_mapa.dart';
import 'preparar_destino.dart';

/// Panel persistente. Su controlador mantiene el desplazamiento y el arrastre
/// en el mismo viewport, incluso al entrar en el buscador.
class HojaRuta extends StatefulWidget {
  const HojaRuta({
    super.key,
    required this.tamanoMapa,
    required this.lateral,
    required this.onAltura,
  });

  final Size tamanoMapa;
  final bool lateral;
  final ValueChanged<double> onAltura;

  @override
  State<HojaRuta> createState() => _HojaRutaState();
}

class _HojaRutaState extends State<HojaRuta> {
  final _control = DraggableScrollableController();
  final _nivel = ValueNotifier((
    compacto: false,
    expandido: false,
    puedeExpandir: true,
  ));
  int _transicion = 0;
  double? _contenidoCompacto, _contenido;
  bool _buscando = false;

  void _medir(double altura, bool compacto) {
    final anterior = compacto ? _contenidoCompacto : _contenido;
    if (anterior != null && (anterior - altura).abs() < 1) return;
    final ajustarCompacto = compacto && _nivel.value.compacto;
    setState(() {
      if (compacto) {
        _contenidoCompacto = altura;
      } else {
        _contenido = altura;
      }
    });
    if (ajustarCompacto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _control.isAttached) _control.jumpTo(_min);
      });
    }
  }

  void _cambiarBusqueda(bool buscando) {
    if (buscando == _buscando) return;
    setState(() => _buscando = buscando);
    if (buscando) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _buscando) _mover(_max);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _control.addListener(_notificar);
  }

  @override
  void didUpdateWidget(covariant HojaRuta oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tamanoMapa.width != widget.tamanoMapa.width) {
      _contenidoCompacto = null;
      _contenido = null;
    }
  }

  @override
  void dispose() {
    _control.dispose();
    _nivel.dispose();
    super.dispose();
  }

  double get _alto => math.max(1, widget.tamanoMapa.height);
  double get _limite => widget.lateral ? .95 : 1 - math.min(100 / _alto, .30);

  double get _min {
    final escala = MediaQuery.textScalerOf(context);
    final reserva = 132 + math.max(0, escala.scale(36) - 36);
    return ((_contenidoCompacto ?? reserva) / _alto).clamp(.05, _limite * .65);
  }

  double get _max {
    if (_buscando || _contenido == null) return _limite;
    final recorridoMinimo = math.min(
      TemaMapa.toque / _alto,
      (_limite - _min) * .25,
    );
    return (_contenido! / _alto).clamp(_min + recorridoMinimo, _limite);
  }

  double get _medio {
    final escala = MediaQuery.textScalerOf(context);
    final objetivo = (360 + escala.scale(24) - 24) / _alto;
    final cabeCompleto =
        !_buscando && _contenido != null && _contenido! <= _max * _alto;
    if (cabeCompleto && _max <= objetivo) return _max;
    final recorrido = _max - _min;
    return objetivo.clamp(_min + recorrido * .40, _min + recorrido * .86);
  }

  void _notificar() {
    if (!_control.isAttached) return;
    final tolerancia = 1 / _alto;
    final alMaximo = _control.size >= _max - tolerancia;
    _nivel.value = (
      compacto: _control.size <= _min + tolerancia,
      expandido: alMaximo && _max - _medio > tolerancia,
      puedeExpandir: !alMaximo,
    );
    widget.onAltura(_control.pixels);
  }

  void _despuesDelLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notificar();
    });
  }

  void _preparar() {
    final orden = ++_transicion;
    // El nuevo estado cambia el tamaño del contenido. Espera a medirlo
    // antes de calcular el punto de ajuste intermedio.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && orden == _transicion) _mover(_medio);
      });
      WidgetsBinding.instance.ensureVisualUpdate();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _mover(double altura) {
    if (!_control.isAttached) return;
    _transicion++;
    if (altura < _control.size) FocusScope.of(context).unfocus();
    if ((altura * _alto - _control.pixels).abs() < 1) return;
    final duracion = TemaMapa.transicion(context);
    if (duracion == Duration.zero) {
      _control.jumpTo(altura);
    } else {
      _control.animateTo(
        altura,
        duration: duracion,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    _despuesDelLayout();
    return DraggableScrollableSheet(
      controller: _control,
      initialChildSize: _medio,
      minChildSize: _min,
      maxChildSize: _max,
      snap: !MediaQuery.disableAnimationsOf(context),
      snapSizes: [_medio],
      snapAnimationDuration: TemaMapa.duracion,
      shouldCloseOnMinExtent: false,
      builder: (context, scroll) => Material(
        color: fondo,
        elevation: 8,
        shadowColor: tinta.withValues(alpha: .25),
        shape: const RoundedRectangleBorder(
          borderRadius: TemaMapa.bordeHoja,
          side: BorderSide(color: borde),
        ),
        clipBehavior: Clip.antiAlias,
        child: ValueListenableBuilder(
          valueListenable: _nivel,
          builder: (context, nivel, _) => PanelRuta(
            scrollController: scroll,
            compacto: nivel.compacto,
            expandido: nivel.expandido,
            minimizar: () => _mover(_min),
            expandir: nivel.puedeExpandir ? () => _mover(_max) : null,
            preparar: _preparar,
            medir: _medir,
            onBusqueda: _cambiarBusqueda,
          ),
        ),
      ),
    );
  }
}
