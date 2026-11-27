import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:potro_mapa/core/errores/mensajes_error.dart';
import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/utils/etiquetas.dart';
import 'package:potro_mapa/features/busqueda/presentation/viewmodels/busqueda_viewmodel.dart';
import 'package:potro_mapa/features/busqueda/presentation/widgets/buscador_texto.dart';
import 'package:potro_mapa/features/busqueda/presentation/widgets/filtro_chips.dart';
import 'package:potro_mapa/features/busqueda/presentation/widgets/resultado_list_tile.dart';

/// Pantalla de búsqueda de espacios del Potro Mapa.
///
/// Al abrirse muestra sugerencias del catálogo. El texto se filtra con debounce
/// y los chips de categoría se combinan con el término escrito, de modo que
/// ningún criterio se pierde al cambiar el otro.
class BusquedaScreen extends ConsumerWidget {
  const BusquedaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resultadosAsync = ref.watch(busquedaViewModelProvider);
    final viewModel = ref.read(busquedaViewModelProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buscar espacios',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
        elevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: moradoUpp,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: BuscadorTexto(
                onChanged: (termino) => viewModel.buscar(termino),
                onSubmitted: (termino) => viewModel.buscar(termino),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: FiltroChips(
                categorias: kCategoriasEspacio,
                seleccionadas: viewModel.categorias,
                onSeleccionada: viewModel.establecerCategorias,
              ),
            ),
            const SizedBox(height: 8),
            if (resultadosAsync.isLoading && resultadosAsync.hasValue)
              const LinearProgressIndicator(
                minHeight: 2,
                color: doradoUpp,
                backgroundColor: borde,
              ),
            _EncabezadoResultados(
              async: resultadosAsync,
              termino: viewModel.termino,
              hayFiltros: viewModel.hayFiltros,
              onLimpiar: viewModel.limpiar,
            ),
            const Divider(height: 1, color: borde),
            Expanded(
              child: resultadosAsync.when(
                skipLoadingOnRefresh: true,
                data: (resultados) {
                  if (resultados.isEmpty) {
                    return _EstadoVacio(
                      termino: viewModel.termino,
                      hayFiltros: viewModel.hayFiltros,
                      onLimpiar: viewModel.limpiar,
                    );
                  }
                  return RefreshIndicator(
                    color: moradoUpp,
                    onRefresh: viewModel.recargar,
                    child: ListView.builder(
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: resultados.length,
                      itemBuilder: (context, index) {
                        final resultado = resultados[index];
                        return ResultadoListTile(
                          resultado: resultado,
                          onTap: () =>
                              context.push('/espacio/${resultado.id}'),
                        );
                      },
                    ),
                  );
                },
                loading: () => const Center(
                  child: CircularProgressIndicator(color: moradoUpp),
                ),
                error: (error, _) => _EstadoError(
                  mensaje: mensajeAmigableError(error),
                  onReintentar: viewModel.recargar,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Encabezado con el conteo de resultados y un acceso para limpiar filtros.
class _EncabezadoResultados extends StatelessWidget {
  final AsyncValue<List<dynamic>> async;
  final String termino;
  final bool hayFiltros;
  final Future<void> Function() onLimpiar;

  const _EncabezadoResultados({
    required this.async,
    required this.termino,
    required this.hayFiltros,
    required this.onLimpiar,
  });

  @override
  Widget build(BuildContext context) {
    final total = async.value?.length ?? 0;
    final mostrarLimpiar = termino.isNotEmpty || hayFiltros;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              termino.isEmpty && !hayFiltros
                  ? 'Sugerencias del campus ($total)'
                  : '$total resultado(s)',
              style: const TextStyle(
                color: tinta,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (mostrarLimpiar)
            TextButton.icon(
              onPressed: onLimpiar,
              icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
              label: const Text('Limpiar'),
              style: TextButton.styleFrom(
                foregroundColor: moradoUpp,
                visualDensity: VisualDensity.compact,
              ),
            ),
        ],
      ),
    );
  }
}

/// Estado sin resultados con un mensaje contextual.
class _EstadoVacio extends StatelessWidget {
  final String termino;
  final bool hayFiltros;
  final Future<void> Function() onLimpiar;

  const _EstadoVacio({
    required this.termino,
    required this.hayFiltros,
    required this.onLimpiar,
  });

  @override
  Widget build(BuildContext context) {
    final mensaje = termino.isNotEmpty
        ? 'No encontramos espacios que coincidan con «$termino».'
        : hayFiltros
            ? 'No hay espacios con las categorías seleccionadas.'
            : 'El catálogo todavía no tiene espacios registrados.';

    return RefreshIndicator(
      color: moradoUpp,
      onRefresh: onLimpiar,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(32),
        children: [
          const SizedBox(height: 40),
          const Icon(Icons.search_off, size: 72, color: borde),
          const SizedBox(height: 16),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: gris,
              fontSize: 14,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Center(
            child: OutlinedButton.icon(
              onPressed: onLimpiar,
              icon: const Icon(Icons.refresh),
              label: const Text('Ver todo el catálogo'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado de error con mensaje traducido y botón de reintento real.
class _EstadoError extends StatelessWidget {
  final String mensaje;
  final Future<void> Function() onReintentar;

  const _EstadoError({
    required this.mensaje,
    required this.onReintentar,
  });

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
              'No se pudo cargar la búsqueda',
              textAlign: TextAlign.center,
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
