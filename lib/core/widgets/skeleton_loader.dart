import 'package:flutter/material.dart';

/// Widget skeleton loader para mostrar estados de carga con animación de pulso.
///
/// Simula la estructura de una pantalla mostrando "huesos" (rectángulos grises)
/// con un efecto de animación mientras se cargan los datos reales. Es
/// reutilizable y se adapta a diferentes layouts.
class SkeletonLoader extends StatefulWidget {
  /// Duración de la animación de pulso en milisegundos.
  final Duration pulseDuration;

  /// Altura del skeleton (si es null, ocupa altura completa).
  final double? height;

  /// Ancho del skeleton (si es null, ocupa ancho completo).
  final double? width;

  const SkeletonLoader({
    super.key,
    this.pulseDuration = const Duration(milliseconds: 1500),
    this.height,
    this.width,
  });

  @override
  State<SkeletonLoader> createState() => _SkeletonLoaderState();
}

/// Estado interno del SkeletonLoader que maneja la animación.
class _SkeletonLoaderState extends State<SkeletonLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: widget.pulseDuration);
    _pulse = Tween<double>(begin: 0.3, end: 1.0)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
    _controller.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: widget.height ?? double.infinity,
              maxWidth: widget.width ?? double.infinity,
            ),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header skeleton
                    _SkeletonRow(width: 100, height: 16, pulse: _pulse),
                    const SizedBox(height: 12),
                    // Body skeletons - edificio
                    _SkeletonRow(width: 200, height: 12, pulse: _pulse),
                    const SizedBox(height: 8),
                    // Buttons skeletons
                    _SkeletonRow(width: 120, height: 12, pulse: _pulse),
                    const SizedBox(height: 8),
                    _SkeletonRow(width: 100, height: 12, pulse: _pulse),
                    const SizedBox(height: 8),
                    _SkeletonRow(width: 80, height: 12, pulse: _pulse),
                    const SizedBox(height: 24),
                    // Action button skeleton
                    _SkeletonRow(width: 140, height: 48, pulse: _pulse),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Fila skeleton individual con animación de pulso.
class _SkeletonRow extends StatelessWidget {
  final double width;
  final double height;
  final Animation<double> pulse;

  const _SkeletonRow({
    required this.width,
    required this.height,
    required this.pulse,
  });

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;

    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: color.withValues(alpha: pulse.value),
            borderRadius: BorderRadius.circular(8),
          ),
        );
      },
    );
  }
}
