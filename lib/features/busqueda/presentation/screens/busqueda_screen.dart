import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errores/mensajes_error.dart';
import '../../../catalogo/presentation/catalogo_providers.dart';
import '../../../../core/tema/tema.dart';
import '../../../../core/utils/etiquetas.dart';
import '../../../../core/utils/texto_busqueda.dart';
import '../../../mapa/presentation/viewmodels/mapa_viewmodel.dart';
import '../../domain/entities/resultado_busqueda.dart';
import '../viewmodels/busqueda_viewmodel.dart';
import '../widgets/buscador_texto.dart';
import '../widgets/filtro_chips.dart';
import '../widgets/resultado_list_tile.dart';

class BusquedaScreen extends ConsumerWidget {
  const BusquedaScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogo = ref.watch(estadoCatalogoProvider);
    final espacios = ref.watch(busquedaViewModelProvider);
    final viewModel = ref.read(busquedaViewModelProvider.notifier);
    final categorias = viewModel.categorias;
    final soloEdificios =
        categorias.length == 1 && categorias.contains('edificio');
    final incluirEdificios =
        categorias.isEmpty || categorias.contains('edificio');
    final edificios = incluirEdificios
        ? ref.watch(edificiosCampusProvider)
        : null;
    final resultados = [
      if (incluirEdificios)
        for (final e in edificios?.value ?? const [])
          if (coincideBusqueda(e.textoBusqueda, viewModel.termino))
            ResultadoBusqueda(
              id: e.id,
              edificioId: e.id,
              nombre: e.nombre,
              tipo: e.codigo,
              edificio: '',
              categoria: 'edificio',
            ),
      if (!soloEdificios) ...espacios.value ?? const <ResultadoBusqueda>[],
    ];
    final fallo = (soloEdificios ? null : espacios.error) ?? edificios?.error;
    final cargando =
        (!soloEdificios && espacios.isLoading) ||
        (edificios?.isLoading ?? false);

    Future<void> recargar() async {
      final actualizacion = ref
          .read(estadoCatalogoProvider.notifier)
          .actualizar(manual: true);
      if (incluirEdificios) ref.invalidate(mapaViewModelProvider);
      if (!soloEdificios) await viewModel.recargar();
      await actualizacion;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buscar en el campus'),
        backgroundColor: moradoUpp,
        foregroundColor: fondo,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: BuscadorTexto(onChanged: viewModel.buscar),
            ),
            FiltroChips(
              categorias: kCategoriasBusqueda,
              seleccionadas: categorias,
              onSeleccionada: viewModel.establecerCategorias,
            ),
            AnimatedSwitcher(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 140),
              child: cargando
                  ? const LinearProgressIndicator(minHeight: 2)
                  : const SizedBox(height: 2),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: recargar,
                child: ListView.builder(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(top: 4, bottom: 20),
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: resultados.length + 1,
                  itemBuilder: (context, index) {
                    if (index > 0) {
                      final resultado = resultados[index - 1];
                      return ResultadoListTile(
                        key: ValueKey('${resultado.categoria}:${resultado.id}'),
                        resultado: resultado,
                      );
                    }
                    if (catalogo.local != null && catalogo.falloActualizacion) {
                      return const ListTile(
                        title: Text('Mostrando el catálogo guardado'),
                        subtitle: Text(
                          'Desliza para reintentar la actualización.',
                        ),
                      );
                    }
                    if (catalogo.fase == FaseCatalogo.actualizando) {
                      return const ListTile(
                        title: Text('Buscando una actualización del catálogo…'),
                      );
                    }
                    if (catalogo.fase == FaseCatalogo.sinCatalogo &&
                        fallo != null) {
                      return ListTile(
                        title: const Text(
                          'No hay un catálogo local disponible',
                        ),
                        trailing: IconButton(
                          tooltip: 'Reintentar',
                          onPressed: recargar,
                          icon: const Icon(Icons.refresh),
                        ),
                      );
                    }
                    if (fallo != null) {
                      return ListTile(
                        leading: const Icon(Icons.cloud_off_outlined),
                        title: Text(mensajeAmigableError(fallo)),
                        subtitle: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: TextButton(
                            onPressed: recargar,
                            child: const Text('Reintentar'),
                          ),
                        ),
                      );
                    }
                    if (resultados.isEmpty && !cargando) {
                      return const ListTile(
                        leading: Icon(Icons.search_off),
                        title: Text('No se encontraron resultados'),
                        subtitle: Text(
                          'Prueba con otro término o cambia los filtros.',
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
