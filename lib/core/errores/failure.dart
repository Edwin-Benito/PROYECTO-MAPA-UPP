/// Representa un error de dominio o de la capa de datos.
///
/// Se utiliza para propagar fallos de negocio y de infraestructura entre
/// capas sin lanzar excepciones que crucen la frontera de dominio.
/// Cada Failure lleva un [message] legible, un [code] opcional para
/// reaccionar programáticamente y la [exception] original cuando aplica.
class Failure {
  /// Mensaje legible del error.
  final String message;

  /// Código del error (ej. 'SERVER_ERROR', 'NOT_FOUND', 'UNAUTHORIZED', etc.).
  final String? code;

  /// Excepción original que provocó el fallo, si existe.
  final dynamic exception;

  const Failure({
    required this.message,
    this.code,
    this.exception,
  });

  /// Fallo genérico del servidor.
  factory Failure.server([String? message]) =>
      Failure(message: message ?? 'Error del servidor', code: 'SERVER_ERROR');

  /// Recurso no encontrado.
  factory Failure.notFound([String? message]) =>
      Failure(message: message ?? 'Recurso no encontrado', code: 'NOT_FOUND');

  /// Usuario no autenticado o sin permisos.
  factory Failure.unauthorized([String? message]) =>
      Failure(message: message ?? 'No autorizado', code: 'UNAUTHORIZED');

  /// Datos de entrada inválidos.
  factory Failure.invalid([String? message]) =>
      Failure(message: message ?? 'Datos inválidos', code: 'INVALID_DATA');

  /// Fallo de red / conexión.
  factory Failure.network([String? message]) =>
      Failure(message: message ?? 'Error de conexión', code: 'NETWORK_ERROR');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Failure &&
          runtimeType == other.runtimeType &&
          message == other.message &&
          code == other.code;

  @override
  int get hashCode => Object.hash(message, code);

  @override
  String toString() => 'Failure(code: $code, message: $message)';
}
