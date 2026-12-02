import 'package:potro_mapa/features/espacio/domain/usecases/obtener_cubiculos.dart';
import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:potro_mapa/features/catalogo/presentation/catalogo_providers.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/espacio_repository.dart';
import 'package:potro_mapa/features/espacio/domain/usecases/obtener_espacio.dart';

/// Proveedor del caso de uso [ObtenerEspacio].
final obtenerEspacioUseCaseProvider = Provider<ObtenerEspacio>((ref) {
  return ObtenerEspacio(ref.read(espacioRepositoryProvider));
});

/// Proveedor del repositorio de espacios.
final espacioRepositoryProvider = Provider<EspacioRepository>((ref) {
  return ref.watch(catalogoLocalProvider);
});

final detalleEspacioProvider = FutureProvider.autoDispose
    .family<EspacioDetalle?, String>((ref, id) {
      ref.watch(revisionCatalogoProvider);
      return ref.watch(obtenerEspacioUseCaseProvider)(id);
    });

final obtenerCubiculosProvider = Provider<ObtenerCubiculos>((ref) {
  return ObtenerCubiculos(ref.watch(catalogoLocalProvider));
});

final cubiculosEspacioProvider = FutureProvider.autoDispose
    .family<List<Cubiculo>, String>((ref, id) {
      ref.watch(revisionCatalogoProvider);
      return ref.watch(obtenerCubiculosProvider)(id);
    });
