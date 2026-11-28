import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:potro_mapa/core/utils/texto_busqueda.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/resultado_busqueda.dart';
import 'package:potro_mapa/features/busqueda/domain/entities/tipo_espacio.dart';
import 'package:potro_mapa/features/busqueda/domain/repositories/busqueda_repository.dart';
import 'package:potro_mapa/features/busqueda/presentation/viewmodels/busqueda_viewmodel.dart';

class _Repositorio implements BusquedaRepository {
  final solicitudes =
      <(String, List<String>, Completer<List<ResultadoBusqueda>>)>[];

  @override
  Future<List<ResultadoBusqueda>> buscarEspacios(
    String termino, {
    List<String>? categorias,
    String? edificioId,
    String? pisoId,
    int limite = 50,
    int desplazamiento = 0,
  }) {
    final respuesta = Completer<List<ResultadoBusqueda>>();
    solicitudes.add((termino, categorias ?? [], respuesta));
    return respuesta.future;
  }

  @override
  Future<List<TipoEspacio>> obtenerTiposEspacio() async => [];
}

void main() {
  test('normaliza mayúsculas, acentos y signos literales', () {
    expect(normalizarBusqueda('  CONSTRUCCIO\u0301N  Ñ '), 'construccion n');
    expect(coincideBusqueda('Sótano · Docencia 2', 'DOC sota'), isTrue);
    final patron = RegExp(patronBusqueda('aula (A.1)'), caseSensitive: false);
    expect(patron.hasMatch('ÁULA (á.1)'), isTrue);
    expect(patron.hasMatch('AULA (A-1)'), isFalse);
  });

  test('combina filtros y omite respuestas y errores anteriores', () async {
    final repositorio = _Repositorio();
    final container = ProviderContainer(
      overrides: [busquedaRepositoryProvider.overrideWithValue(repositorio)],
    );
    addTearDown(container.dispose);
    expect(container.read(busquedaViewModelProvider).isLoading, isTrue);
    await Future<void>.delayed(Duration.zero);
    final modelo = container.read(busquedaViewModelProvider.notifier);
    final primera = modelo.buscar('lab');
    final segunda = modelo.establecerCategorias(['laboratorio']);
    expect(repositorio.solicitudes.last.$1, 'lab');
    expect(repositorio.solicitudes.last.$2, ['laboratorio']);

    const esperado = ResultadoBusqueda(
      id: 'lab',
      nombre: 'Laboratorio',
      tipo: 'Laboratorio',
      edificio: 'Docencia',
      categoria: 'laboratorio',
    );
    repositorio.solicitudes.last.$3.complete([esperado]);
    await segunda;
    repositorio.solicitudes[1].$3.completeError(StateError('obsoleta'));
    await primera;
    repositorio.solicitudes[0].$3.complete([]);
    expect(container.read(busquedaViewModelProvider).value, [esperado]);

    final reintento = modelo.recargar();
    repositorio.solicitudes.last.$3.completeError(StateError('sin conexión'));
    await reintento;
    expect(container.read(busquedaViewModelProvider).hasError, isTrue);
  });
}
