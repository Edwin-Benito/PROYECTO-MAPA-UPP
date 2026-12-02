import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../mapa/data/offline/offline_database.dart';
import '../data/catalogo_local.dart';
import '../data/fuente_catalogo.dart';
import '../data/snapshot_catalogo.dart';

final catalogoLocalProvider = Provider<CatalogoLocal>(
  (ref) => CatalogoLocal(
    () => OfflineDatabase().database,
    () async => SnapshotCatalogo.decodificar(
      await rootBundle.loadString('assets/catalogo/inicial.json'),
    ),
  ),
);

final almacenCatalogoProvider = Provider<AlmacenCatalogo>(
  (ref) => ref.watch(catalogoLocalProvider),
);

final fuenteCatalogoProvider = Provider<FuenteCatalogo?>((ref) {
  const url = String.fromEnvironment('CATALOGO_SNAPSHOT_URL');
  if (url.isEmpty) return null;
  return () => FuenteCatalogoHttp(Uri.parse(url)).cargar();
});

enum FaseCatalogo { preparando, disponible, actualizando, sinCatalogo }

typedef EstadoCatalogo = ({
  FaseCatalogo fase,
  VersionCatalogo? local,
  bool falloActualizacion,
  int revision,
});

final estadoCatalogoProvider =
    NotifierProvider<EstadoCatalogoNotifier, EstadoCatalogo>(
      EstadoCatalogoNotifier.new,
    );

final revisionCatalogoProvider = Provider<int>(
  (ref) => ref.watch(estadoCatalogoProvider.select((s) => s.revision)),
);

class EstadoCatalogoNotifier extends Notifier<EstadoCatalogo> {
  Future<void>? _operacion;
  DateTime? _ultimoIntento;
  static const _intervalo = Duration(minutes: 5);

  @override
  EstadoCatalogo build() => (
    fase: FaseCatalogo.preparando,
    local: null,
    falloActualizacion: false,
    revision: 0,
  );

  Future<void> actualizar({bool manual = false}) {
    final pendiente = _operacion;
    if (pendiente != null) return pendiente;
    return _operacion = _actualizar(manual)
        .whenComplete(() => _operacion = null);
  }

  void _publicar(
    FaseCatalogo fase,
    VersionCatalogo? local, {
    bool falloActualizacion = false,
  }) {
    final anterior = state.local;
    state = (
      fase: fase,
      local: local,
      falloActualizacion: falloActualizacion,
      revision:
          state.revision +
          (anterior != null &&
                  local != null &&
                  anterior.version != local.version
              ? 1
              : 0),
    );
  }

  Future<void> _actualizar(bool manual) async {
    final almacen = ref.read(almacenCatalogoProvider);
    var local = state.local;
    if (local == null) {
      _publicar(FaseCatalogo.preparando, null);
      try {
        local = await almacen.preparar();
      } catch (_) {
        if (ref.mounted) _publicar(FaseCatalogo.sinCatalogo, null);
        return;
      }
      if (!ref.mounted) return;
      _publicar(FaseCatalogo.disponible, local);
    }
    final fuente = ref.read(fuenteCatalogoProvider);
    if (fuente == null) return;
    final ahora = DateTime.now();
    final ultimo = _ultimoIntento;
    if (!manual && ultimo != null && ahora.difference(ultimo) < _intervalo) {
      return;
    }
    _ultimoIntento = ahora;
    _publicar(FaseCatalogo.actualizando, local);
    try {
      final snapshot = await fuente();
      if (!ref.mounted) return;
      final actualizado = snapshot.version > local.version
          ? await almacen.instalar(snapshot)
          : local;
      if (ref.mounted) _publicar(FaseCatalogo.disponible, actualizado);
    } catch (_) {
      if (ref.mounted) {
        _publicar(FaseCatalogo.disponible, local, falloActualizacion: true);
      }
    }
  }
}
