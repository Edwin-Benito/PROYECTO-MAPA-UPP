/// Detalle completo de un espacio físico del campus UPP.
///
/// Entidad de dominio: no depende de capas de datos ni de frameworks externos.
class EspacioDetalle {
  /// Identificador único del espacio.
  final String id;
  final String? edificioId;
  final String? pisoNombre;

  /// Nombre del espacio (ej. "Aula 201", "Biblioteca Central").
  final String nombre;

  /// Tipo de espacio (ej. "Aula", "Laboratorio", "Oficina", "Auditorio").
  final String tipo;

  /// Categoría normalizada del tipo (ej. "aula", "laboratorio", "oficina").
  /// Corresponde al CHECK de `catalogo.tipos_espacio.categoria`.
  final String categoria;

  /// Nombre del edificio donde se ubica.
  final String edificio;

  /// Número de piso, si aplica.
  final int? piso;

  /// Descripción opcional del espacio.
  final String? descripcion;

  /// Capacidad de aforo, si está registrada.
  final int? capacidad;

  /// Instrucciones o puntos de acceso, si existen.
  final String? accesos;

  /// Estado del espacio (ej. "activo", "inactivo", "en_mantenimiento").
  final String estado;

  /// Coordenadas dentro del mapa (ej. {lat, lng} o {x, y}).
  final Map<String, dynamic>? coordenadas;

  const EspacioDetalle({
    required this.id,
    this.edificioId,
    this.pisoNombre,
    required this.nombre,
    required this.tipo,
    required this.edificio,
    this.categoria = '',
    this.piso,
    this.descripcion,
    this.capacidad,
    this.accesos,
    required this.estado,
    this.coordenadas,
  });

  /// Crea una copia de este espacio actualizando solo los campos indicados.
  EspacioDetalle copyWith({
    String? edificioId,
    String? pisoNombre,
    String? id,
    String? nombre,
    String? tipo,
    String? categoria,
    String? edificio,
    int? piso,
    String? descripcion,
    int? capacidad,
    String? accesos,
    String? estado,
    Map<String, dynamic>? coordenadas,
    bool clearCoordenadas = false,
  }) {
    return EspacioDetalle(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      tipo: tipo ?? this.tipo,
      categoria: categoria ?? this.categoria,
      edificio: edificio ?? this.edificio,
      piso: piso ?? this.piso,
      edificioId: edificioId ?? this.edificioId,
      pisoNombre: pisoNombre ?? this.pisoNombre,
      descripcion: descripcion ?? this.descripcion,
      capacidad: capacidad ?? this.capacidad,
      accesos: accesos ?? this.accesos,
      estado: estado ?? this.estado,
      coordenadas: clearCoordenadas ? null : (coordenadas ?? this.coordenadas),
    );
  }

  @override
  String toString() {
    return 'EspacioDetalle(id: $id, nombre: $nombre, tipo: $tipo, '
        'edificio: $edificio, estado: $estado)';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is EspacioDetalle &&
            runtimeType == other.runtimeType &&
            id == other.id;
  }

  @override
  int get hashCode => id.hashCode;
}
