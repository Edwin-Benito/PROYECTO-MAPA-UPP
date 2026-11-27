# Potro Mapa — Progreso de implementación

## Fase 1 · SDK oficial de Mapbox

- Implementación en la copia local de `main`, inicialmente limpia. Flutter 3.50.0, Dart 3.14.0 y Mapbox Flutter 3.36.0. El plugin federado usa Mapbox nativo 11.36.0 en Android/iOS y GL JS en Web. [Requisitos y configuración de Mapbox](https://docs.mapbox.com/flutter/maps/api/latest/).
- `MapWidget` en Android, iOS y Web. FlutterMap se conserva para Linux, que carece de implementación oficial. Se conectó el catálogo de Riverpod a los pines y el carrusel, con selección, zoom 14–20, límites de cámara y botón para recentrar. Cambiar de estilo vuelve al campus o al edificio seleccionado.
- El perímetro existente y los edificios se renderizan mediante capas GeoJSON. La capa de ruta espera una geometría calculada por un proveedor. La pantalla carga el catálogo sin consultar el grafo provisional, cuyo código anterior sigue reservado a su método legado. La revisión puntual confirmó 31 elementos Placemark y cero LineString en el KML original, aristas SQL por Haversine y repositorios de navegación y búsqueda que consultan Supabase.
- `config.env` local contiene un token con prefijo público `pk.`. El SDK se inicializa antes de montar el mapa y admite un valor público con `--dart-define`. Se retiró `provider` y su dependencia transitiva `nested`. Riverpod, FlutterMap, latlong2 y las dependencias de SQLite se conservan.
- Se generaron `ios/` y `web/` desde un proyecto temporal, conservando los proyectos existentes. iOS usa el mínimo 15.0 de la plantilla y Swift Package Manager. El proyecto Android ya declaraba Internet y el mínimo de Flutter. El plugin establece su repositorio Maven. No hizo falta configurar MCP.

## Validación de fase 1

- Laptop del usuario. Flutter 3.50.0, Dart 3.14.0, Android SDK 36 y Java 17. Emulador `micro_ai` disponible. `flutter pub get` correcto, `flutter analyze` con 0 errores, 4 advertencias y 38 avisos, y `flutter test` con 40/40 pruebas aprobadas. Cambios locales sin commit ni push.
- Entorno de Codex. Compilación Web correcta. Android quedó bloqueado al iniciar el servicio de bloqueo de Gradle. La compilación iOS sigue pendiente en macOS con Xcode. Queda pendiente probar la interacción del mapa en los tres destinos.

## Fase 2 · GeoJSON del campus

- `tools/kml_a_geojson.py` genera cuatro colecciones con las 31 marcas de `docs/UPP.kml` y permite comprobar que los archivos coinciden con `--check`. El KML original se conserva intacto. Los archivos contienen 1 perímetro, 7 puntos y 7 polígonos de edificios, 10 accesos y 6 vértices de referencia.
- Los identificadores del KML se conservan. Los códigos `CAMPUS`, `DOC-1`, `DOC-2` y `BIB-01` corresponden al catálogo. Los dos accesos de la segunda planta de la biblioteca se registran en nivel 2. Los diez accesos quedan excluidos como destinos pendientes de verificación.
- Mapbox carga el perímetro y los polígonos de edificios desde los archivos GeoJSON. Ambos renderizadores derivan los límites de cámara del perímetro y usan los puntos del KML como respaldo de las coordenadas de Supabase. Se retiraron los vértices duplicados de Dart.
- Se eliminaron los cuatro imports sin uso y `path 1.9.1` pasó a dependencia directa porque SQLite usa `join()`. `flutter pub get --offline` correcto. Nuevo `flutter analyze` con 0 errores, 0 advertencias y 37 avisos informativos. Se repitió `flutter test`, bloqueado al abrir un socket en `127.0.0.1` antes de ejecutar las pruebas. Compilación Web correcta con los cuatro GeoJSON empaquetados. La comparación de identificadores y coordenadas 2D frente al KML y la regeneración con `--check` pasaron.

Siguiente sesión. Probar el perímetro, los polígonos, los pines y la cámara con el emulador `micro_ai` y en navegador, y validar los accesos exteriores con datos verificados del campus.
