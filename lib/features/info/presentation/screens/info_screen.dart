import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/widgets/seccion_titulo.dart';
import 'package:potro_mapa/core/widgets/tarjeta_info.dart';

/// Pantalla estática con información general del Potro Mapa.
///
/// No realiza consultas a red ni depende de estado: todos los datos mostrados
/// son descriptivos del campus y de la aplicación.
class InfoScreen extends StatelessWidget {
  const InfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Información',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: const [
          _Cabecera(),
          SizedBox(height: 24),
          SeccionTitulo(
            'El campus en datos',
            icono: Icons.insights_outlined,
          ),
          SizedBox(height: 10),
          TarjetaInfo(child: _DatosCampus()),
          SizedBox(height: 24),
          SeccionTitulo(
            '¿Qué puedes hacer?',
            icono: Icons.explore_outlined,
          ),
          SizedBox(height: 10),
          TarjetaInfo(child: _ListaAcciones()),
          SizedBox(height: 24),
          SeccionTitulo('Tecnología', icono: Icons.memory_outlined),
          SizedBox(height: 10),
          TarjetaInfo(child: _Tecnologias()),
          SizedBox(height: 20),
          _AccesoPrivacidad(),
          SizedBox(height: 24),
          _PieVersion(),
        ],
      ),
    );
  }
}

/// Cabecera con degradado institucional y logotipo textual.
class _Cabecera extends StatelessWidget {
  const _Cabecera();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [moradoUpp, Color(0xFF6E3494), doradoUpp],
        ),
      ),
      padding: const EdgeInsets.all(22),
      child: Stack(
        children: [
          // Círculos decorativos con transparencia.
          Positioned(
            right: -40,
            top: -46,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: fondo.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            left: -34,
            bottom: -60,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                color: fondo.withValues(alpha: 0.06),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: fondo,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'PM',
                      style: TextStyle(
                        color: moradoUpp,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'POTRO MAPA',
                          style: TextStyle(
                            color: fondo,
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Universidad Politécnica de Pachuca',
                          style: TextStyle(
                            color: Color(0xE6FFFFFF),
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(height: 1, color: fondo.withValues(alpha: 0.24)),
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined, color: fondo, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Mapa interactivo del campus, guiado por datos del KML.',
                      style: TextStyle(
                        color: fondo.withValues(alpha: 0.92),
                        fontSize: 13,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Cuatro indicadores del campus en una cuadrícula de dos columnas.
class _DatosCampus extends StatelessWidget {
  const _DatosCampus();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _DatoCampus(
                icono: Icons.apartment,
                valor: '3',
                etiqueta: 'Edificios',
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _DatoCampus(
                icono: Icons.layers,
                valor: '7',
                etiqueta: 'Niveles de edificios',
              ),
            ),
          ],
        ),
        SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _DatoCampus(
                icono: Icons.fence_outlined,
                valor: '6',
                etiqueta: 'Puntos de perímetro',
              ),
            ),
            SizedBox(width: 16),
            Expanded(
              child: _DatoCampus(
                icono: Icons.category_outlined,
                valor: '6',
                etiqueta: 'Categorías de espacio',
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        Divider(height: 1, color: borde),
        SizedBox(height: 12),
        _NotaEstructura(
          texto: 'DOC-1 y BIB-01: 2 niveles cada uno '
              '(Planta Baja y Planta Alta).',
        ),
        SizedBox(height: 6),
        _NotaEstructura(
          texto: 'DOC-2: 3 niveles '
              '(Sótano, Planta Intermedia y Segundo Piso).',
        ),
        SizedBox(height: 6),
        _NotaEstructura(
          texto: 'Perímetro del campus: 1 nivel contenedor.',
        ),
      ],
    );
  }
}

/// Nota descriptiva de la estructura de niveles del campus.
class _NotaEstructura extends StatelessWidget {
  const _NotaEstructura({required this.texto});

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Icon(Icons.circle, size: 5, color: doradoUpp),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: const TextStyle(color: gris, fontSize: 12, height: 1.35),
          ),
        ),
      ],
    );
  }
}

/// Indicador individual de la tarjeta "El campus en datos".
class _DatoCampus extends StatelessWidget {
  const _DatoCampus({
    required this.icono,
    required this.valor,
    required this.etiqueta,
  });

  final IconData icono;
  final String valor;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: moradoUpp.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icono, color: moradoUpp, size: 22),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                valor,
                style: const TextStyle(
                  color: tinta,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                etiqueta,
                style: const TextStyle(
                  color: gris,
                  fontSize: 12,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Lista de acciones disponibles (y futuras) dentro de la aplicación.
class _ListaAcciones extends StatelessWidget {
  const _ListaAcciones();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _AccionItem(
          icono: Icons.map_outlined,
          titulo: 'Explora el mapa interactivo',
          descripcion:
              'Ubica los edificios del campus y consulta sus pisos disponibles.',
        ),
        _SeparadorAccion(),
        _AccionItem(
          icono: Icons.search,
          titulo: 'Busca por nombre o categoría',
          descripcion:
              'Encuentra aulas, laboratorios, biblioteca, cafetería y más.',
        ),
        _SeparadorAccion(),
        _AccionItem(
          icono: Icons.article_outlined,
          titulo: 'Consulta la ficha de un espacio',
          descripcion:
              'Revisa la información del espacio y reporta datos incorrectos.',
        ),
        _SeparadorAccion(),
        _AccionItem(
          icono: Icons.route_outlined,
          titulo: 'Rutas dentro del campus',
          descripcion: 'Cálculo de trayectorias entre espacios.',
          proximamente: true,
        ),
      ],
    );
  }
}

/// Fila de una acción dentro de la tarjeta "¿Qué puedes hacer?".
class _AccionItem extends StatelessWidget {
  const _AccionItem({
    required this.icono,
    required this.titulo,
    required this.descripcion,
    this.proximamente = false,
  });

  final IconData icono;
  final String titulo;
  final String descripcion;
  final bool proximamente;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: doradoUpp.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icono, color: doradoUpp, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      titulo,
                      style: const TextStyle(
                        color: tinta,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (proximamente)
                    Container(
                      margin: const EdgeInsets.only(left: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: doradoUpp.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Próximamente',
                        style: TextStyle(
                          color: doradoUpp,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                descripcion,
                style: const TextStyle(
                  color: gris,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Separador vertical entre acciones.
class _SeparadorAccion extends StatelessWidget {
  const _SeparadorAccion();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 12),
      child: Divider(height: 1, color: borde),
    );
  }
}

/// Chips con las tecnologías utilizadas por la aplicación.
class _Tecnologias extends StatelessWidget {
  const _Tecnologias();

  static const List<String> _nombres = [
    'Flutter',
    'Riverpod',
    'Supabase',
    'PostgreSQL',
    'OpenStreetMap',
  ];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final nombre in _nombres)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: moradoUpp.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: moradoUpp.withValues(alpha: 0.18)),
            ),
            child: Text(
              nombre,
              style: const TextStyle(
                color: moradoUpp,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

/// Acceso a la política de privacidad como pantalla completa.
class _AccesoPrivacidad extends StatelessWidget {
  const _AccesoPrivacidad();

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
      ),
      child: ListTile(
        onTap: () => context.push('/privacidad'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: moradoUpp.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.lock_outline, color: moradoUpp, size: 20),
        ),
        title: const Text(
          'Política de privacidad',
          style: TextStyle(
            color: tinta,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: const Text(
          'Consulta cómo tratamos la información',
          style: TextStyle(color: gris, fontSize: 12.5),
        ),
        trailing: const Icon(Icons.chevron_right, color: gris),
      ),
    );
  }
}

/// Pie con la versión y el origen de los datos.
class _PieVersion extends StatelessWidget {
  const _PieVersion();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Versión 1.0.0 · Avance 40% · Datos del KML del campus',
      textAlign: TextAlign.center,
      style: TextStyle(color: gris, fontSize: 11.5, height: 1.4),
    );
  }
}
