import 'package:potro_mapa/features/espacio/domain/usecases/obtener_cubiculos.dart';
import 'package:potro_mapa/features/espacio/domain/entities/cubiculo.dart';
import 'package:potro_mapa/features/espacio/data/repositories/cubiculos_repository_impl.dart';
import 'package:potro_mapa/features/espacio/data/datasources/supabase_cubiculos_datasource.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:potro_mapa/core/di/providers.dart';
import 'package:potro_mapa/features/espacio/data/datasources/supabase_espacio_datasource.dart';
import 'package:potro_mapa/features/espacio/data/repositories/espacio_repository_impl.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/espacio_repository.dart';
import 'package:potro_mapa/features/espacio/domain/usecases/obtener_espacio.dart';

/// Proveedor del caso de uso [ObtenerEspacio].
final obtenerEspacioUseCaseProvider = Provider<ObtenerEspacio>((ref) {
  return ObtenerEspacio(ref.read(espacioRepositoryProvider));
});

/// Proveedor del repositorio de espacios.
final espacioRepositoryProvider = Provider<EspacioRepository>((ref) {
  return EspacioRepositoryImpl(ref.read(supabaseEspacioDataSourceProvider));
});

/// Proveedor de la fuente de datos de Supabase para espacios.
final supabaseEspacioDataSourceProvider = Provider<SupabaseEspacioDataSource>((
  ref,
) {
  return SupabaseEspacioDataSource(ref.read(supabaseClientProvider));
});

final detalleEspacioProvider = FutureProvider.autoDispose
    .family<EspacioDetalle?, String>(
      (ref, id) => ref.watch(obtenerEspacioUseCaseProvider)(id),
    );

final obtenerCubiculosProvider = Provider<ObtenerCubiculos>((ref) {
  final fuente = SupabaseCubiculosDataSource(ref.watch(supabaseClientProvider));
  return ObtenerCubiculos(CubiculosRepositoryImpl(fuente));
});

final cubiculosEspacioProvider = FutureProvider.autoDispose
    .family<List<Cubiculo>, String>(
      (ref, id) => ref.watch(obtenerCubiculosProvider)(id),
    );
