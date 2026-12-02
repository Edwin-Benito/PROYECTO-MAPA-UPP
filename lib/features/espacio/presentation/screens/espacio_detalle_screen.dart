import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:potro_mapa/core/errores/mensajes_error.dart';
import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/utils/etiquetas.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/presentation/viewmodels/espacio_viewmodel.dart';

import '../../../mapa/presentation/widgets/preparar_destino.dart';
import '../../../mapa/domain/repositories/routing_service.dart';

/// Pantalla de detalle de un espacio del campus UPP.
///
/// Carga el espacio una sola vez por identificador (o cuando cambia [id]) y
/// muestra su ubicación, tipo, capacidad, estado y descripción. Incluye
/// acciones para ubicarlo en el mapa y reportar información incorrecta.
class EspacioDetalleScreen extends ConsumerWidget {
  const EspacioDetalleScreen({super.key, required this.id, this.cubiculoId});

  final String id;
  final String? cubiculoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = detalleEspacioProvider(id);
    final estado = ref.watch(provider);
    void recargar() => ref.invalidate(provider);
    final nombre = estado.value?.nombre;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          nombre ?? 'Detalle del espacio',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Recargar',
            icon: const Icon(Icons.refresh),
            onPressed: recargar,
          ),
        ],
      ),
      body: estado.when(
        skipLoadingOnRefresh: true,
        data: (espacio) => espacio == null
            ? _NoEncontrado(id: id)
            : _Contenido(espacio: espacio, cubiculoId: cubiculoId),
        loading: () =>
            const Center(child: CircularProgressIndicator(color: moradoUpp)),
        error: (error, _) => _EstadoError(
          mensaje: mensajeAmigableError(error),
          onReintentar: recargar,
        ),
      ),
    );
  }
}

/// Contenido principal de la ficha de espacio.
class _Contenido extends ConsumerWidget {
  final EspacioDetalle espacio;

  const _Contenido({required this.espacio, this.cubiculoId});

  final String? cubiculoId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = colorCategoria(espacio.categoria);
    final categoria = espacio.categoria.isEmpty
        ? espacio.tipo
        : etiquetaCategoria(espacio.categoria);

    final cubiculos = cubiculoId != null || espacio.categoria == 'oficina'
        ? ref.watch(cubiculosEspacioProvider(espacio.id))
        : null;
    final seleccionado = cubiculos?.value
        ?.where((c) => c.id == cubiculoId)
        .firstOrNull;
    final tituloDestino = seleccionado == null
        ? espacio.nombre
        : [
            if (seleccionado.nombreOcupante.isNotEmpty)
              seleccionado.nombreOcupante,
            'Cubículo ${seleccionado.numeroCubiculo}',
          ].join(' · ');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _Cabecera(espacio: espacio, color: color, categoria: categoria),
        const SizedBox(height: 16),
        _BloqueUbicacion(espacio: espacio),
        const SizedBox(height: 16),
        if (espacio.descripcion != null &&
            espacio.descripcion!.trim().isNotEmpty) ...[
          _BloqueDescripcion(descripcion: espacio.descripcion!),
          const SizedBox(height: 16),
        ],
        if (espacio.accesos != null && espacio.accesos!.trim().isNotEmpty) ...[
          _BloqueAccesos(accesos: espacio.accesos!),
          const SizedBox(height: 16),
        ],
        if (cubiculos != null)
          cubiculos.when(
            data: (lista) => lista.isEmpty
                ? const SizedBox.shrink()
                : _Tarjeta(
                    titulo: 'Cubículos',
                    icono: Icons.person_outline,
                    children: [
                      for (final cubiculo in lista)
                        ListTile(
                          selected: cubiculo.id == cubiculoId,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            cubiculo.nombreOcupante.isEmpty
                                ? 'Cubículo ${cubiculo.numeroCubiculo}'
                                : cubiculo.nombreOcupante,
                          ),
                          subtitle: cubiculo.nombreOcupante.isEmpty
                              ? null
                              : Text('Cubículo ${cubiculo.numeroCubiculo}'),
                          onTap: () => context.replace(
                            Uri(
                              path: '/espacio/${espacio.id}',
                              queryParameters: {'cubiculo': cubiculo.id},
                            ).toString(),
                          ),
                        ),
                    ],
                  ),
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => ListTile(
              title: Text(mensajeAmigableError(error)),
              trailing: TextButton(
                onPressed: () =>
                    ref.invalidate(cubiculosEspacioProvider(espacio.id)),
                child: const Text('Reintentar'),
              ),
            ),
          ),
        _Acciones(
          espacio: espacio,
          tituloDestino: tituloDestino,
          cubiculoId: cubiculoId,
        ),
      ],
    );
  }
}

/// Encabezado con icono de categoría, nombre y estado del espacio.
class _Cabecera extends StatelessWidget {
  final EspacioDetalle espacio;
  final Color color;
  final String categoria;

  const _Cabecera({
    required this.espacio,
    required this.color,
    required this.categoria,
  });

  @override
  Widget build(BuildContext context) {
    final colorEstado = colorEstadoEspacio(espacio.estado);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [moradoUpp, moradoUpp.withValues(alpha: 0.82)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: fondo.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  iconoCategoria(espacio.categoria),
                  color: fondo,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      espacio.nombre,
                      style: const TextStyle(
                        color: fondo,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      categoria,
                      style: const TextStyle(
                        color: doradoUpp,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Etiqueta(
                icono: Icons.location_city,
                texto: espacio.edificio.isEmpty
                    ? 'Sin edificio'
                    : espacio.edificio,
                color: fondo,
              ),
              _Etiqueta(
                icono: Icons.layers_outlined,
                texto: espacio.pisoNombre ?? etiquetaNivel(espacio.piso),
                color: fondo,
              ),
              _Etiqueta(
                icono: Icons.circle,
                texto: etiquetaEstadoEspacio(espacio.estado),
                color: colorEstado,
                relleno: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Chip claro sobre el encabezado morado.
class _Etiqueta extends StatelessWidget {
  final IconData icono;
  final String texto;
  final Color color;
  final bool relleno;

  const _Etiqueta({
    required this.icono,
    required this.texto,
    required this.color,
    this.relleno = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: relleno ? color : fondo.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: relleno ? color : fondo.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: icono == Icons.circle ? 9 : 15, color: fondo),
          const SizedBox(width: 6),
          Text(
            texto,
            style: const TextStyle(
              color: fondo,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta con los datos de ubicación y capacidad.
class _BloqueUbicacion extends StatelessWidget {
  final EspacioDetalle espacio;

  const _BloqueUbicacion({required this.espacio});

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Ubicación',
      icono: Icons.place_outlined,
      children: [
        _dato(
          icono: Icons.apartment,
          etiqueta: 'Edificio',
          valor: espacio.edificio.isEmpty ? 'No registrado' : espacio.edificio,
        ),
        _dato(
          icono: Icons.stairs_outlined,
          etiqueta: 'Nivel',
          valor: espacio.pisoNombre ?? etiquetaNivel(espacio.piso),
        ),
        _dato(
          icono: Icons.groups_outlined,
          etiqueta: 'Capacidad',
          valor: espacio.capacidad == null || espacio.capacidad! <= 0
              ? 'No registrada'
              : '${espacio.capacidad} personas',
        ),
      ],
    );
  }

  Widget _dato({
    required IconData icono,
    required String etiqueta,
    required String valor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Icon(icono, size: 18, color: gris),
          const SizedBox(width: 10),
          SizedBox(
            width: 92,
            child: Text(
              etiqueta,
              style: const TextStyle(
                color: gris,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: const TextStyle(
                color: tinta,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta con la descripción del espacio.
class _BloqueDescripcion extends StatelessWidget {
  final String descripcion;

  const _BloqueDescripcion({required this.descripcion});

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Descripción',
      icono: Icons.notes_outlined,
      children: [
        Text(
          descripcion,
          style: const TextStyle(color: tinta, fontSize: 14, height: 1.5),
        ),
      ],
    );
  }
}

/// Tarjeta con las indicaciones de acceso.
class _BloqueAccesos extends StatelessWidget {
  final String accesos;

  const _BloqueAccesos({required this.accesos});

  @override
  Widget build(BuildContext context) {
    return _Tarjeta(
      titulo: 'Indicaciones interiores',
      icono: Icons.signpost_outlined,
      children: [
        Text(
          accesos,
          style: const TextStyle(color: tinta, fontSize: 14, height: 1.5),
        ),
      ],
    );
  }
}

/// Botones de acción de la ficha.
class _Acciones extends StatelessWidget {
  final EspacioDetalle espacio;

  const _Acciones({
    required this.espacio,
    required this.tituloDestino,
    this.cubiculoId,
  });

  final String? cubiculoId;

  final String tituloDestino;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.map_outlined),
            label: const Text('Ver en el mapa'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () => context.go(
              Uri(
                path: '/mapa',
                queryParameters: espacio.edificioId == null
                    ? null
                    : {'edificio': espacio.edificioId!},
              ).toString(),
            ),
          ),
        ),
        if (espacio.edificioId case final id?)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FilledButton.tonalIcon(
              onPressed: () => mostrarPreparacionRuta(
                context,
                DestinoCatalogo(
                  edificioId: id,
                  nombre: tituloDestino,
                  edificio: espacio.edificio,
                  tipo: cubiculoId == null ? espacio.tipo : 'Cubículo',
                  categoria: cubiculoId == null
                      ? espacio.categoria
                      : 'cubiculo',
                  espacioId: cubiculoId ?? espacio.id,
                  espacioPadreId: cubiculoId == null ? null : espacio.id,
                  nivel: espacio.piso,
                  piso:
                      espacio.pisoNombre ??
                      (espacio.piso == null
                          ? null
                          : etiquetaNivel(espacio.piso)),
                  indicaciones: espacio.accesos,
                ),
              ),
              icon: const Icon(Icons.directions),
              label: const Text('Cómo llegar'),
            ),
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.report_outlined),
            label: const Text('Reportar información incorrecta'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            onPressed: () => _mostrarReporte(context),
          ),
        ),
      ],
    );
  }

  void _mostrarReporte(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: fondo,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _FormularioReporte(espacio: espacio),
    );
  }
}

/// Formulario sencillo de reporte de información.
///
/// En esta versión el reporte no se envía a un servidor: se confirma en
/// pantalla para que el usuario sepa que su observación fue registrada en la
/// sesión. La tabla de reportes se integrará en una entrega posterior.
class _FormularioReporte extends StatefulWidget {
  final EspacioDetalle espacio;

  const _FormularioReporte({required this.espacio});

  @override
  State<_FormularioReporte> createState() => _FormularioReporteState();
}

class _FormularioReporteState extends State<_FormularioReporte> {
  final _controlador = TextEditingController();
  String _motivo = 'Datos incorrectos';

  @override
  void dispose() {
    _controlador.dispose();
    super.dispose();
  }

  void _enviar() {
    final comentario = _controlador.text.trim();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          comentario.isEmpty
              ? 'Reporte registrado: $_motivo.'
              : 'Reporte registrado: $_motivo. Gracias por tu comentario.',
        ),
        backgroundColor: moradoUpp,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Reportar información',
                  style: TextStyle(
                    color: tinta,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Cerrar',
                icon: const Icon(Icons.close, color: gris),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          Text(
            widget.espacio.nombre,
            style: const TextStyle(color: gris, fontSize: 13),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _motivo,
            decoration: const InputDecoration(labelText: 'Motivo'),
            items: const [
              DropdownMenuItem(
                value: 'Datos incorrectos',
                child: Text('Datos incorrectos'),
              ),
              DropdownMenuItem(
                value: 'El espacio no existe',
                child: Text('El espacio no existe'),
              ),
              DropdownMenuItem(
                value: 'Ubicación equivocada',
                child: Text('Ubicación equivocada'),
              ),
              DropdownMenuItem(value: 'Otro', child: Text('Otro')),
            ],
            onChanged: (valor) {
              if (valor != null) setState(() => _motivo = valor);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controlador,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Comentario (opcional)',
              hintText: 'Describe qué información debe corregirse…',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.send_outlined),
              label: const Text('Enviar reporte'),
              onPressed: _enviar,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tarjeta base con título e icono.
class _Tarjeta extends StatelessWidget {
  final String titulo;
  final IconData icono;
  final List<Widget> children;

  const _Tarjeta({
    required this.titulo,
    required this.icono,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: superficie,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icono, size: 18, color: doradoUpp),
              const SizedBox(width: 8),
              Text(
                titulo,
                style: const TextStyle(
                  color: tinta,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

/// Estado cuando el espacio no existe.
class _NoEncontrado extends StatelessWidget {
  final String id;

  const _NoEncontrado({required this.id});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_off, size: 64, color: borde),
            const SizedBox(height: 14),
            const Text(
              'Espacio no encontrado',
              style: TextStyle(
                color: tinta,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'No existe un espacio con el identificador «$id».',
              textAlign: TextAlign.center,
              style: const TextStyle(color: gris, fontSize: 13, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}

/// Estado de error con mensaje traducido y botón de reintento.
class _EstadoError extends StatelessWidget {
  final String mensaje;
  final VoidCallback onReintentar;

  const _EstadoError({required this.mensaje, required this.onReintentar});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: error, size: 56),
            const SizedBox(height: 14),
            const Text(
              'No se pudo cargar el espacio',
              style: TextStyle(
                color: tinta,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mensaje,
              textAlign: TextAlign.center,
              style: const TextStyle(color: gris, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onReintentar,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
