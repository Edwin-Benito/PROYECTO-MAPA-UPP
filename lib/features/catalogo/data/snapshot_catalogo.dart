import 'dart:convert';

typedef FilaCatalogo = Map<String, Object?>;

const tablasCatalogo = [
  'edificios',
  'pisos',
  'tipos',
  'espacios',
  'cubiculos',
  'planos',
];

final _id = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9:_-]{0,127}$');
final _codigo = RegExp(r'^[A-Z0-9][A-Z0-9_-]{0,63}$');

/// Publicación completa del inventario público. Todas las filas son visibles.
final class SnapshotCatalogo {
  static const maxBytes = 4 * 1024 * 1024;
  static const maxFilas = 20000;

  SnapshotCatalogo._(this.version, this._tablas);

  final int version;
  final Map<String, List<FilaCatalogo>> _tablas;

  List<FilaCatalogo> filas(String tabla) => _tablas[tabla]!;

  factory SnapshotCatalogo.decodificar(String contenido) {
    if (utf8.encode(contenido).length > maxBytes) {
      _invalido('tamaño');
    }
    final documento = jsonDecode(contenido);
    if (documento is! Map<String, dynamic> ||
        documento['esquema'] is! int ||
        documento['esquema'] != 1 ||
        documento['completo'] != true ||
        documento['version'] is! int ||
        (documento['version'] as int) < 1 ||
        (documento['version'] as int) > 0x7fffffff ||
        documento['conteos'] is! Map<String, dynamic>) {
      _invalido('encabezado');
    }
    const campos = {
      'esquema',
      'version',
      'completo',
      'conteos',
      ...tablasCatalogo,
    };
    final conteos = documento['conteos'] as Map<String, dynamic>;
    if (documento.keys.any((campo) => !campos.contains(campo)) ||
        conteos.keys.any((campo) => !tablasCatalogo.contains(campo))) {
      _invalido('campos de publicación');
    }
    final tablas = <String, List<FilaCatalogo>>{};
    final ids = <String, Set<String>>{};
    for (final tabla in tablasCatalogo) {
      final filas = documento[tabla];
      if (filas is! List ||
          filas.length > maxFilas ||
          conteos[tabla] is! int ||
          conteos[tabla] != filas.length) {
        _invalido('conteo de $tabla');
      }
      final conjunto = ids[tabla] = <String>{};
      tablas[tabla] = List.unmodifiable([
        for (final fila in filas) _validarFila(tabla, fila, conjunto),
      ]);
    }
    if (ids['edificios']!.isEmpty) _invalido('catálogo sin edificios');
    final codigos = <String>{};
    final niveles = <(Object?, Object?)>{};
    final numeros = <(Object?, Object?)>{};
    final versionesPlano = <(Object?, Object?)>{};
    for (final fila in tablas['edificios']!) {
      final codigo = fila['codigo'] as String;
      if (!codigos.add(codigo) || codigo == 'CAMPUS') {
        _invalido('código de edificio duplicado o reservado');
      }
    }
    for (final fila in tablas['pisos']!) {
      if (!ids['edificios']!.contains(fila['edificio_id']) ||
          !niveles.add((fila['edificio_id'], fila['numero']))) {
        _invalido('relación de piso');
      }
    }
    for (final fila in tablas['espacios']!) {
      if (!ids['pisos']!.contains(fila['piso_id']) ||
          !ids['tipos']!.contains(fila['tipo_id'])) {
        _invalido('relación de espacio');
      }
    }
    for (final fila in tablas['cubiculos']!) {
      if (!ids['espacios']!.contains(fila['espacio_id']) ||
          ids['espacios']!.contains(fila['id']) ||
          !numeros.add((fila['espacio_id'], fila['numero_cubiculo']))) {
        _invalido('relación de cubículo');
      }
    }
    for (final fila in tablas['planos']!) {
      if (!ids['pisos']!.contains(fila['piso_id']) ||
          !versionesPlano.add((fila['piso_id'], fila['version']))) {
        _invalido('relación de plano');
      }
    }
    return SnapshotCatalogo._(documento['version'] as int, tablas);
  }
}

Never _invalido(String campo) =>
    throw FormatException('Catálogo inválido: $campo.');

FilaCatalogo _validarFila(String tabla, Object? entrada, Set<String> ids) {
  if (entrada is! Map<String, dynamic>) _invalido(tabla);
  final id = _texto(entrada, 'id');
  if (!_id.hasMatch(id) || !ids.add(id)) _invalido('identificador de $tabla');
  final fila = <String, Object?>{'id': id};
  switch (tabla) {
    case 'edificios':
      final codigo = _texto(entrada, 'codigo');
      if (!_codigo.hasMatch(codigo)) _invalido('código de edificio');
      fila['codigo'] = codigo;
      fila['nombre'] = _texto(entrada, 'nombre');
      fila['alias'] = _alias(entrada);
      final tipo = entrada['tipo_edificio'];
      fila['tipo_edificio'] = null;
      fila['coordenadas'] = null;
      if (tipo != null) {
        if (!const {
          'acceso_directo',
          'modulo_interno',
          'cafeteria',
          'tienda',
        }.contains(tipo)) {
          _invalido('tipo de edificio');
        }
        fila['tipo_edificio'] = tipo;
      }
      final punto = entrada['coordenadas'];
      if (punto != null) {
        if (punto is! Map<String, dynamic>) _invalido('coordenadas');
        fila['coordenadas'] = Map<String, Object?>.unmodifiable({
          'lat': _coordenada(punto['lat'], 90),
          'lng': _coordenada(punto['lng'], 180),
        });
      }
    case 'pisos':
      fila['edificio_id'] = _texto(entrada, 'edificio_id');
      fila['numero'] = _entero(entrada, 'numero', -100, 100);
      fila['nombre'] = _texto(entrada, 'nombre');
    case 'tipos':
      fila['nombre'] = _texto(entrada, 'nombre');
      fila['categoria'] = _texto(entrada, 'categoria');
      fila['icono'] = _opcional(entrada, 'icono');
    case 'espacios':
      fila['piso_id'] = _texto(entrada, 'piso_id');
      fila['tipo_id'] = _texto(entrada, 'tipo_id');
      fila['nombre'] = _texto(entrada, 'nombre');
      fila['codigo'] = _opcional(entrada, 'codigo');
      fila['alias'] = _alias(entrada);
      fila['descripcion'] = _opcional(entrada, 'descripcion');
      fila['accesos'] = _opcional(entrada, 'accesos');
      fila['estado'] = _texto(entrada, 'estado');
      fila['capacidad'] = null;
      if (entrada['capacidad'] != null) {
        fila['capacidad'] = _entero(entrada, 'capacidad', 0, 100000);
      }
    case 'cubiculos':
      fila['espacio_id'] = _texto(entrada, 'espacio_id');
      fila['numero_cubiculo'] = _texto(entrada, 'numero_cubiculo');
    case 'planos':
      fila['piso_id'] = _texto(entrada, 'piso_id');
      fila['version'] = _entero(entrada, 'version', 1, 0x7fffffff);
      final url = Uri.tryParse(_texto(entrada, 'url'));
      if (url == null ||
          url.scheme != 'https' ||
          url.host.isEmpty ||
          url.userInfo.isNotEmpty ||
          url.hasQuery ||
          url.hasFragment) {
        _invalido('URL de plano');
      }
      fila['url'] = url.toString();
      fila['formato'] = _texto(entrada, 'formato');
      fila['publicado_en'] = _opcional(entrada, 'publicado_en');
  }
  if (entrada.keys.any((campo) => !fila.containsKey(campo))) {
    _invalido('campo fuera de la publicación pública en $tabla');
  }
  return Map.unmodifiable(fila);
}

String _texto(FilaCatalogo fila, String campo) {
  final valor = _opcional(fila, campo);
  if (valor == null || valor.isEmpty) _invalido(campo);
  return valor;
}

String? _opcional(FilaCatalogo fila, String campo) {
  final valor = fila[campo];
  if (valor == null) return null;
  if (valor is! String || valor.length > 4096 || valor.contains('\u0000')) {
    _invalido(campo);
  }
  return valor.trim();
}

List<String> _alias(FilaCatalogo fila) {
  final alias = fila['alias'];
  if (alias == null) return const [];
  if (alias is! List || alias.length > 20) _invalido('alias');
  return List.unmodifiable([
    for (final texto in alias) _texto({'alias': texto}, 'alias'),
  ]);
}

int _entero(FilaCatalogo fila, String campo, int min, int max) {
  final valor = fila[campo];
  if (valor is! int || valor < min || valor > max) _invalido(campo);
  return valor;
}

double _coordenada(Object? valor, int max) {
  if (valor is! num || !valor.isFinite || valor.abs() > max) {
    _invalido('coordenadas');
  }
  return valor.toDouble();
}
