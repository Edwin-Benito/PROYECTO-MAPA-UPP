/// Entidad de dominio: Edificio de la universidad.
///
/// Representa un edificio del catálogo de la UPP. No depende de capas de
/// datos ni de frameworks externos.
class Edificio {
  /// Identificador único del edificio.
  final String id;

  /// Nombre legible del edificio (ej. "Edificio Central").
  final String nombre;

  /// Código interno del edificio (ej. "EC-01").
  final String codigo;

  final List<String> alias;

  String get textoBusqueda => [nombre, codigo, id, ...alias].join(' ');

  /// Coordenadas geográficas del edificio (lat/lng u otros campos del mapa).
  /// Puede ser `null` si aún no se han georreferenciado.
  final Map<String, dynamic>? coordenadas;

  /// Indica si el edificio está activo y debe mostrarse en el catálogo.
  final bool activo;

  /// Tipo de edificio: `acceso_directo` (tiene puerta al perímetro),
  /// `modulo_interno` (solo aulas internas), `cafeteria`, `tienda`.
  final String tipoEdificio;

  const Edificio({
    required this.id,
    required this.nombre,
    required this.codigo,
    this.coordenadas,
    this.alias = const [],
    this.activo = true,
    this.tipoEdificio = 'acceso_directo',
  });

  /// Crea una copia del edificio con los campos indicados reemplazados.
  Edificio copyWith({
    String? id,
    String? nombre,
    String? codigo,
    Map<String, dynamic>? coordenadas,
    bool? activo,
    List<String>? alias,
    String? tipoEdificio,
  }) {
    return Edificio(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      codigo: codigo ?? this.codigo,
      coordenadas: coordenadas ?? this.coordenadas,
      activo: activo ?? this.activo,
      alias: alias ?? this.alias,
      tipoEdificio: tipoEdificio ?? this.tipoEdificio,
    );
  }

  /// Indica si este edificio puede ser origen o destino de una ruta
  /// (tiene nodo de acceso al perímetro).
  bool get esNodoRuta =>
      tipoEdificio == 'acceso_directo' || tipoEdificio == 'cafeteria';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Edificio &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          nombre == other.nombre &&
          codigo == other.codigo &&
          coordenadas == other.coordenadas &&
          activo == other.activo &&
          tipoEdificio == other.tipoEdificio &&
          alias.length == other.alias.length &&
          alias.asMap().entries.every((e) => e.value == other.alias[e.key]);

  @override
  int get hashCode => Object.hash(
    id,
    nombre,
    codigo,
    coordenadas,
    activo,
    tipoEdificio,
    Object.hashAll(alias),
  );

  @override
  String toString() => 'Edificio(id: $id, nombre: $nombre, codigo: $codigo)';
}
