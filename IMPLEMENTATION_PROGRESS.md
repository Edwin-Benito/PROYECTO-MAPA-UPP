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

## Consolidación móvil

- Distribución Android/iOS con Mapbox como único renderizador. Se retiraron los proyectos Web/Linux, FlutterMap, el renderizador raster y los marcadores Flutter duplicados. Linux sigue disponible para desarrollo y el conversor geográfico.
- Reutilizados Mapa, Buscar, Detalle, Info, Privacidad, el carrusel y el selector de plantas. El pin, la tarjeta y el resultado de edificio abren el mismo panel. Riverpod carga las plantas por edificio y los espacios por expansión, en páginas de 25. El buscador del edificio reutiliza el repositorio global.
- Búsqueda parcial con normalización, filtros, contexto de planta y consultas obsoletas descartadas. Profesores y cubículos se muestran si existe el catálogo de cubículos. Las fichas y resultados permiten preparar un destino y consultar indicaciones textuales registradas.
- Origen por edificio con buscador o GPS puntual en primer plano. Se comprueban permiso, servicios, precisión y antigüedad. El indicador de Mapbox expira y la aplicación no guarda historial. No se solicita ubicación en segundo plano.
- Cámara animada con espacio para el panel, expansión nativa, transiciones ligeras y respuesta háptica de selección. Se respeta el movimiento reducido. Cambiar el estilo conserva la instancia de Mapbox y se actualizan solo las fuentes GeoJSON que cambiaron. Rendimiento pendiente de medición en dispositivo. Se trabajó sobre el diseño del repositorio, ya que el enlace al prototipo Figma no se pudo abrir en este entorno.
- `RoutingService` define los orígenes y accesos verificados y devuelve geometría, métricas e instrucciones. El Dijkstra anterior sigue aislado en `MapaViewModel.calcularRutaEntreEdificios`. Se conserva hasta validar un reemplazo. Los diez accesos del KML siguen excluidos, incluidos los dos de la segunda planta de la biblioteca. Valhalla, la sincronización SQLite, FTS5 en dispositivos y la descarga de mapas quedan pendientes.

### Validación móvil

- `flutter pub get --offline` y `python3 tools/kml_a_geojson.py --check` correctos. Normalización verificada adicionalmente con Dart. El análisis dio 0 errores, 0 advertencias y 38 avisos informativos (salida 1). Compiló el bundle Flutter arm64 y `MainActivity.kt` se compiló de forma aislada contra Android 36 y el embedding de Flutter.
- Se añadieron seis pruebas de búsqueda y filtros, selección y respuestas tardías, carga diferida, navegación y permisos simulados. `flutter test` quedó bloqueado antes de ejecutar casos por el socket local. Las 40 pruebas históricas de la laptop corresponden al estado anterior.
- `flutter build apk --debug` quedó bloqueado en `FileLockContentionHandler`. ADB tampoco puede abrir su socket, aunque el SDK reconoce `micro_ai`. iOS requiere macOS con Xcode.

Siguiente fase. Validar edificios, capas, GPS y permisos en `micro_ai` y en iOS. Después verificar los accesos exteriores y probar la viabilidad de Valhalla nativo offline. Medir fluidez y verificar FTS5 en los dispositivos objetivo.

## Fase 2.5 · Corrección del carrusel

- Laptop del usuario, antes de esta corrección. `flutter pub get` correcto. `flutter analyze` con 0 errores, 0 advertencias y 38 avisos. `flutter test` con 45 pruebas aprobadas y una fallida. El flujo de búsqueda → edificio → plantas detectó un desbordamiento horizontal de 8.8 px en el carrusel.
- El carrusel ajusta ancho y altura según el espacio y el escalado de texto. Conserva el código, el nombre, el color de selección y la acción de abrir las plantas. El chevrón señala la acción, cuyo texto y nombre completo están disponibles en la ayuda. El carrusel deja espacio para el mapa y los controles adoptan una fila cuando la altura es reducida.
- Se añadieron tres pruebas con nombre y código largos, pantalla de 280 px, texto al 200 % y orientación horizontal compacta. Se conserva la prueba del flujo de exploración. Se corrigieron avisos de comentarios, const y llaves, y dos APIs obsoletas con reemplazo directo. Se mantuvo la misma clave pública de Supabase y las versiones de dependencias.
- Entorno de Codex. `flutter pub get --offline` correcto. `flutter analyze` dio 0 errores, 0 advertencias y 25 avisos de Material, con salida 1. `flutter test` se bloqueó antes de ejecutar casos al abrir un socket en `127.0.0.1`. El APK se bloqueó al inicializar `FileLockContentionHandler` en Gradle. Una prueba aislada con `flutter_tester` renderizó y seleccionó la tarjeta sin errores a 280 px, a 320 px con texto al 200 % y en horizontal con texto al 200 %. La suite completa y la instalación del APK quedan pendientes en la laptop.

## Fase 3A · Cartografía peatonal y laboratorio Valhalla

- Perímetro KML verificado. La región inicial añade aproximadamente 1 km por lado. Se documentaron los diez accesos y su distancia al contorno asociado. Todos siguen excluidos como destinos, incluidos los dos del nivel 2 de la biblioteca.
- Se preparó el flujo Geofabrik → Osmium → tiles y servicio local Valhalla 3.9.3, fijado por digest. El laboratorio registra procedencia, cobertura, tamaños, tiempos y sondas peatonales. Los comandos y el procedimiento de revisión de campo están en [ROUTING_ENGINE.md](ROUTING_ENGINE.md).
- Pruebas ejecutadas en este entorno. `python3 tools/kml_a_geojson.py --check` y siete pruebas Python con datos sintéticos aprobadas. Descarga real bloqueada por DNS, Osmium ausente y acceso al daemon de Docker denegado. La fase queda pendiente de extraer cartografía real, medir los tiles y ejecutar las pruebas del servicio.
