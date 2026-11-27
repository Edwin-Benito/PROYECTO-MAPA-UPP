import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:potro_mapa/core/di/providers.dart';
import 'package:potro_mapa/features/espacio/data/datasources/supabase_espacio_datasource.dart';
import 'package:potro_mapa/features/espacio/data/repositories/espacio_repository_impl.dart';
import 'package:potro_mapa/features/espacio/domain/entities/espacio_detalle.dart';
import 'package:potro_mapa/features/espacio/domain/repositories/espacio_repository.dart';
import 'package:potro_mapa/features/espacio/domain/usecases/obtener_espacio.dart';

/// ViewModel del detalle de un espacio.
///
/// Expone el estado como [AsyncValue] y permite cargar el detalle de un
/// espacio por su identificador mediante el caso de uso [ObtenerEspacio].
class EspacioViewModel extends Notifier<AsyncValue<EspacioDetalle?>> {
  @override
  AsyncValue<EspacioDetalle?> build() {
    return const AsyncValue.data(null);
  }

  /// Carga el detalle del espacio con [espacioId].
  ///
  /// Mientras se consulta, el estado es [AsyncValue.loading]. Al finalizar,
  /// contiene el espacio encontrado o `null` si no existe. En caso de error,
  /// el estado guarda la excepción y el stack trace para mostrarlo en pantalla.
  Future<void> cargarEspacio(String espacioId) async {
    state = const AsyncValue.loading();
    try {
      final espacio = await ref.read(obtenerEspacioUseCaseProvider)(espacioId);
      state = AsyncValue.data(espacio);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }
}

/// Proveedor del [EspacioViewModel] del detalle de espacio.
final espacioViewModelProvider =
    NotifierProvider<EspacioViewModel, AsyncValue<EspacioDetalle?>>(
  EspacioViewModel.new,
);

/// Proveedor del caso de uso [ObtenerEspacio].
final obtenerEspacioUseCaseProvider = Provider<ObtenerEspacio>((ref) {
  return ObtenerEspacio(ref.read(espacioRepositoryProvider));
});

/// Proveedor del repositorio de espacios.
final espacioRepositoryProvider = Provider<EspacioRepository>((ref) {
  return EspacioRepositoryImpl(ref.read(supabaseEspacioDataSourceProvider));
});

/// Proveedor de la fuente de datos de Supabase para espacios.
final supabaseEspacioDataSourceProvider =
    Provider<SupabaseEspacioDataSource>((ref) {
  return SupabaseEspacioDataSource(ref.read(supabaseClientProvider));
});
