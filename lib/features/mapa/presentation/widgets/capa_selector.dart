import 'package:flutter/material.dart';

import 'package:potro_mapa/core/tema/tema.dart';
import 'package:potro_mapa/core/utils/etiquetas.dart';
import 'package:potro_mapa/features/mapa/domain/entities/piso.dart';
import 'package:potro_mapa/features/mapa/presentation/viewmodels/mapa_viewmodel.dart';

/// Panel inferior con los niveles de un edificio.
///
/// Se muestra como [BottomSheet] dentro de [MapaScreen]. Lista los pisos
/// cargados en el ViewModel y, si existe un plano para alguno, permite abrirlo.
class CapaSelector extends StatelessWidget {
  /// ViewModel del mapa (para leer pisos y plano).
  final MapaViewModel viewModel;

  const CapaSelector({
    super.key,
    required this.viewModel,
  });

  @override
  Widget build(BuildContext context) {
    final edificio = viewModel.edificioSeleccionado;
    final pisos = viewModel.pisos;
    final plano = viewModel.plano;

    if (edificio == null) {
      return const SizedBox.shrink();
    }

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      child: Material(
        color: fondo,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: borde,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: moradoUpp.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      edificio.codigo,
                      style: const TextStyle(
                        color: moradoUpp,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          edificio.nombre,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(
                                color: tinta,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${pisos.length} nivel(es) disponible(s)',
                          style: const TextStyle(color: gris, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    icon: const Icon(Icons.close, color: gris),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: borde),
            if (pisos.isEmpty)
              const Padding(
                padding: EdgeInsets.all(28),
                child: Column(
                  children: [
                    Icon(Icons.layers_clear_outlined, size: 40, color: borde),
                    SizedBox(height: 10),
                    Text(
                      'Este edificio no tiene niveles registrados.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: gris, fontSize: 13),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  itemCount: pisos.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, color: borde),
                  itemBuilder: (context, index) {
                    final piso = pisos[index];
                    return _FilaPiso(
                      piso: piso,
                      tienePlano: plano?.pisoId == piso.id,
                      onTap: () async {
                        await viewModel.cargarPlano(piso.id);
                        if (context.mounted) Navigator.of(context).pop();
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

/// Fila de un nivel dentro del panel de pisos.
class _FilaPiso extends StatelessWidget {
  final Piso piso;
  final bool tienePlano;
  final VoidCallback onTap;

  const _FilaPiso({
    required this.piso,
    required this.tienePlano,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: doradoUpp.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(
          etiquetaNivel(piso.numero) == 'Sótano'
              ? 'S'
              : '${piso.numero}',
          style: const TextStyle(
            color: moradoUpp,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
      title: Text(
        piso.nombre,
        style: const TextStyle(
          color: tinta,
          fontWeight: FontWeight.w600,
          fontSize: 14.5,
        ),
      ),
      subtitle: Text(
        etiquetaNivel(piso.numero),
        style: const TextStyle(color: gris, fontSize: 12),
      ),
      trailing: Icon(
        tienePlano ? Icons.check_circle : Icons.chevron_right,
        color: tienePlano ? moradoUpp : gris,
        size: 22,
      ),
    );
  }
}
