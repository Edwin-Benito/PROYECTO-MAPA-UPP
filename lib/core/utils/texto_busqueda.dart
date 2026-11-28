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

bool coincideBusqueda(String valor, String consulta) {
  final objetivo = normalizarBusqueda(valor);
  return normalizarBusqueda(consulta).split(' ').every(objetivo.contains);
}

/// Expresión POSIX para buscar un fragmento literal con variantes de acentos.
String patronBusqueda(String fragmento) =>
    normalizarBusqueda(fragmento).split('').map((letra) {
      final variantes = _variantes[letra];
      return variantes == null ? RegExp.escape(letra) : '[$variantes]';
    }).join();
