const _variantes = {
  'a': 'aáàäâã',
  'e': 'eéèëê',
  'i': 'iíìïî',
  'o': 'oóòöôõ',
  'u': 'uúùüû',
  'n': 'nñ',
};

String normalizarBusqueda(String texto) {
  var normalizado = texto.trim().toLowerCase();
  for (final grupo in _variantes.entries) {
    normalizado = normalizado.replaceAll(RegExp('[${grupo.value}]'), grupo.key);
  }
  return normalizado
      .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
      .replaceAll(RegExp(r'\s+'), ' ');
}

/// La consulta puede estar vacía para mostrar sugerencias, o tener dos caracteres.
bool consultaBusquedaValida(String consulta) {
  final normalizada = normalizarBusqueda(consulta);
  return normalizada.isEmpty || normalizada.runes.length >= 2;
}

bool coincideBusqueda(String valor, String consulta) {
  if (!consultaBusquedaValida(consulta)) return false;
  final objetivo = normalizarBusqueda(valor);
  return normalizarBusqueda(consulta).split(' ').every(objetivo.contains);
}

/// Expresión POSIX para buscar un fragmento literal con variantes de acentos.
String patronBusqueda(String fragmento) =>
    normalizarBusqueda(fragmento).split('').map((letra) {
      final variantes = _variantes[letra];
      return variantes == null ? RegExp.escape(letra) : '[$variantes]';
    }).join();
