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
- Seguimiento. Las sondas locales archivadas del grafo inicial sí muestran rutas sobre el extracto Geofabrik y un error 171 fuera de cobertura. El PBF local pesa 18 125 bytes y el tar indexado, 30 720 bytes. Sigue abierta la fase 3A mientras se corrige la cartografía en JOSM y se validan los accesos en campo.

## Fase 3B · Integración HTTP y guiado manual

- Cliente Valhalla con `RoutingService` y Riverpod, URL por `VALHALLA_BASE_URL`, Polyline6, unidades del dominio y errores diferenciados. Las selecciones y cancelaciones invalidan resultados pendientes. El modo opcional `VALHALLA_TEST_ACCESS=true` se limita a compilaciones debug y a dos candidatos del laboratorio. Los diez accesos institucionales quedan excluidos en producción.
- Panel de ruta no modal con selección de origen y destino, búsqueda reutilizada, GPS puntual, intercambio entre edificios, resumen y avance manual. Mapbox encuadra la geometría y distingue los extremos. Se conservan las indicaciones interiores del catálogo como información posterior al arribo exterior.
- Validación local. `flutter pub get --offline` correcto con un SDK temporal. Análisis con 0 errores, 0 advertencias y 25 avisos de import de Material. `flutter test` bloqueado al abrir el socket del ejecutor en `127.0.0.1`. Pasaron `python3 tools/kml_a_geojson.py --check` y `git diff --check`. Una prueba aislada de Flutter procesó la respuesta real archivada de 414 m y ejercitó la selección y el guiado en 280 × 520 y 560 × 320, ambos con texto al 200 %. También comprobó el paso del panel de plantas al de ruta.
- Pendiente. Ejecutar la suite y validar el servicio en vivo, el encuadre y los estilos de Mapbox en Android e iOS con la configuración de [ROUTING_ENGINE.md](ROUTING_ENGINE.md). Estado de 3B pendiente de integración móvil. La ejecución nativa offline queda para una fase posterior.

### Corrección de las dos pruebas al 200 %

- Ubuntu, antes del ajuste. 60 pruebas aprobadas y dos fallidas (280 × 520 y 560 × 320). Se reportaron un toque en «Destino» fuera del área alcanzable y una búsqueda posterior sin elemento.
- Los casos arrastran la vista desplazable del panel hasta que la opción recibe el toque. Confirman la apertura del selector antes de elegir el resultado y comprueban que el origen y el mapa siguen disponibles. La interfaz no requirió ajustes.
- Los dos casos corregidos pasaron en el ejecutor aislado de Flutter con las advertencias de hit testing tratadas como errores. El fallo de Ubuntu no se reprodujo en ese ejecutor con las pruebas anteriores. `flutter test` siguió bloqueado por el socket local. `flutter analyze` registró 0 errores, 0 advertencias y 25 avisos de Material. `git diff --check` pasó.

## Fase 3B.1 · Navegación por espacios y ubicación

- Punto de partida comprobado en Ubuntu por el desarrollador. 62/62 pruebas, análisis con 0 errores y 0 advertencias, instalación Android correcta y HTTP 200 desde Flutter con el GPS simulado dentro del campus. Dos sondas del grafo inicial se omitieron por falta de candidatos adecuados.
- Origen y destino admiten espacios, edificios y GPS para el origen. Se conserva la identidad del espacio y del cubículo, el edificio, nivel y referencias interiores. El buscador reutiliza catálogo y filtros. Un acceso se resuelve por nivel cuando existe una asociación verificada. Para dos espacios del mismo edificio se muestra información del catálogo sin cálculo exterior.
- Separados los controles, el botón de direcciones y la escala métrica. Se aplicaron temas Android derivados de AppCompat para las vistas nativas de Mapbox. El GPS puntual usa un estado compartido, encuadre único, caducidad y cancelación al suspenderse. El caballo se dibuja localmente con un trazado vectorial y la precisión se representa con un polígono geodésico.
- Valhalla valida las coordenadas y los límites extraídos de `graph/metrics.json` antes de enviar HTTP. Se distinguen los errores estructurados del motor y se conservan la cancelación, el descarte de resultados tardíos y el guiado manual. El modo debug sigue limitando los accesos provisionales a dos candidatos.
- Validación local. 71/71 pruebas en el ejecutor aislado de Flutter, con avisos de hit testing tratados como errores. `flutter test` quedó bloqueado en el socket local. `flutter analyze` registró 0 errores, 0 advertencias y 25 avisos de Material. Pasaron el conversor KML, la generación de configuración del grafo, `git diff --check`, la compilación aislada de Kotlin y la compilación de recursos Android con AAPT2.
- Pendiente en dispositivos. ADB quedó bloqueado en este entorno. Se requiere validar el APK, la apariencia y los estilos de Mapbox, la restauración del marcador y la interacción GPS real en Android e iOS. 3A sigue abierta para JOSM y la verificación de accesos. Los comandos actualizados están en [ROUTING_ENGINE.md](ROUTING_ENGINE.md).

### Corrección de la prueba con teclado al 200 %

- Ubuntu, antes del ajuste. 70 pruebas aprobadas y una fallida. El toque inmediato en «Destino» exigía que el control ya estuviera visible. Ocurrió antes de abrir el teclado o lanzar la búsqueda.
- La prueba arrastra el panel cuando un control queda fuera de su área visible y toca únicamente controles alcanzables. Comprueba la apertura del buscador, el teclado, la selección del aula y la visibilidad del área del mapa antes, durante y después de la búsqueda. Se conservan 560 × 320 y el escalado al 200 %.
- Pasaron el caso específico y la suite de 71/71 en el ejecutor aislado de Flutter con hit testing estricto. El fallo anterior de Ubuntu no se reprodujo allí. El ejecutor estándar de `flutter test` quedó bloqueado por el socket local. `flutter analyze` registró 0 errores, 0 advertencias y los 25 avisos conocidos. `git diff --check` pasó.

## Fase 3B.2 · Mapa, catálogo y hoja de navegación

- Los accesos Buscar y Cómo llegar se sitúan sobre el carrusel flotante. Las tarjetas conservan sus nombres y códigos, dejan visible parte de la siguiente y se desplazan hacia el edificio seleccionado en el mapa. Los controles laterales y las atribuciones de Mapbox tienen posiciones propias.
- La hoja persistente mantiene el mapa montado. Ofrece tamaños minimizado, intermedio y expandido por gesto y por botones. Al minimizar conserva recorrido y paso. Cerrar, limpiar el recorrido y finalizar el guiado son acciones separadas. El encuadre se vuelve a calcular al asentarse la hoja. El perímetro se dibuja discontinuo y el recorrido mantiene su contorno blanco.
- El selector vacío consulta los espacios publicados, además de presentar los edificios disponibles. La verificación de accesos se aplica al cálculo de ruta. Mi ubicación actual se elige en el campo Origen. Los tokens de `tema_mapa.dart` aplican la paleta UPP, objetivos táctiles de 48 dp y movimiento reducido.
- Validación local. 74/74 pruebas con el ejecutor aislado de Flutter y hit testing estricto, incluido el caso horizontal con teclado y texto al 200 %. `flutter analyze` informó 0 errores, 0 advertencias y 27 avisos de import de Material. Pasaron el conversor KML y `git diff --check`. El socket local bloqueó `flutter test` y ADB, y el plugin Dart no encontró ningún proceso DTD para recargar.
- Se revisaron siete capturas aisladas en `/tmp/potro-3b2-capturas/`, con datos de catálogo de prueba y la respuesta archivada de 414 m de Valhalla. Se mejoró el contraste de los filtros, la pista de progreso, la altura inicial del guiado y el espacio para «Iniciar guiado» en la hoja minimizada a partir de la revisión. Las capturas muestran el área reservada al mapa. La comprobación de teselas, marcadores, atribuciones y gestos nativos sigue pendiente.

Para validar en Android, inicia el grafo y ejecuta `flutter run` con el manifiesto y las opciones de emulador de [ROUTING_ENGINE.md](ROUTING_ENGINE.md#fase-3b1--espacios-cobertura-y-ubicación). Revisa el carrusel y sus controles, abre ambos selectores con teclado, calcula la ruta, prueba minimizar y expandir, y confirma un paso. Repite en horizontal y con texto al 200 %. Guarda cada estado con `adb -s emulator-5554 exec-out screencap -p > /tmp/potro-estado.png`, usando un nombre distinto por estado.

### Regresiones de la hoja de navegación

- Ubuntu reportó 72/74. Se reprodujeron ambos fallos con `FLUTTER_TEST=true`, que selecciona el binding automatizado de `flutter test`. El ejecutor aislado anterior usaba el binding en vivo. Desactivar las fuentes de assets por sí solo no reprodujo los fallos.
- La aserción de la hoja minimizada comparaba los bordes inferiores del botón «Iniciar guiado» y de la hoja. Detectó un recorte real de 4 dp (784 frente a 780) después de asentarse la animación. El mínimo reserva espacio para el tirador, el título, el resumen, la acción y el padding. La prueba verifica la contención completa del botón, el área liberada, la misma superficie del mapa, los extremos de la ruta, su geometría y el paso al volver a expandir.
- A 560 × 320 y 200 %, «Destino» seguía presente, pero los arrastres cortos primero expandían la hoja y luego desplazaban 25 dp por gesto. El centro del selector aún quedaba fuera del viewport al terminar el bucle. La prueba expande con el botón accesible, busca el campo por clave estable y arrastra el viewport desde su borde. También verifica que el teclado siga abierto mientras se alcanza y selecciona el resultado.
- Los dos casos específicos y la suite de 74/74 pasaron con el binding automatizado y hit testing estricto en el ejecutor aislado. El comando estándar `flutter test` quedó bloqueado por el socket en `127.0.0.1`, tanto para los casos específicos como para la suite. `flutter analyze` informó 0 errores, 0 advertencias y 27 avisos de Material. El conversor KML y `git diff --check` pasaron. Queda pendiente confirmar la suite estándar en Ubuntu y la representación nativa de los marcadores en Android. ADB no pudo abrir su socket en el sandbox.

## Fase 3B.3 · Refinamiento de la hoja, la cámara y el GPS

- La hoja mide el contenido compacto y el contenido desplazable. El resumen de vista previa destaca el tiempo y ofrece iniciar el guiado. El resumen de guiado muestra el destino, la distancia restante y el paso con su progreso. Cambiar de altura conserva el recorrido y el paso. Finalizar el guiado vuelve al resumen, limpiar borra el recorrido y cerrar sale de la navegación. El guiado abre a altura intermedia y el buscador puede ocupar la altura disponible.
- La tarjeta de maniobra usa el tipo estructurado de Valhalla y un icono neutral para códigos desconocidos. La vista previa prioriza el acceso exterior, el tiempo y las acciones del recorrido. Los campos de origen y destino mantienen el contexto del catálogo y la selección GPS integrada.
- Mapbox conserva la instancia y restaura las capas. El encuadre inicial usa el área disponible después de descontar hoja, atribución y controles. Si queda poco espacio, se conserva la cámara y se puede encuadrar al recuperar espacio o con «Encuadrar recorrido». El origen verde y la bandera dorada se dibujan por encima de los edificios. El caballo se mantiene por encima de los extremos y el círculo de precisión queda debajo del trazado.
- Un único flujo GPS nativo funciona con la aplicación activa y el mapa visible. La comprobación de un permiso previo es silenciosa. La solicitud de permiso se realiza al usar la ubicación. Android limita la entrega a intervalos de alrededor de 10 s. iOS admite una entrega más temprana cuando hay desplazamiento. La fecha y la precisión se conservan en memoria y el marcador se retira cuando una muestra deja de ser reciente. El centrado se solicita solo desde el control de ubicación. La posición nueva se usa en un recálculo manual y no modifica el origen de un recorrido existente.
- Las regresiones anteriores se mantienen cubiertas. El borde inferior se compara con el contenedor real de la acción. En horizontal a 560 × 320 y texto al 200 %, la prueba alcanza el campo por clave, escribe con el teclado visible, selecciona el resultado y confirma que sigue la misma superficie del mapa. Las capturas también reprodujeron una segunda transición problemática entre los dos resúmenes compactos. La medición anticipada de la variante compacta evita cambiar el mínimo en mitad del cierre.

- Validación de esta fase. Las pruebas específicas y la suite de **80/80** pasaron en `flutter_tester` aislado con `FLUTTER_TEST=true`, binding automatizado y hit testing estricto. Usa el mismo binding de las pruebas de widgets de Flutter y carga la suite directamente, así que no sustituye el transporte ni el aislamiento por archivo de `flutter test`. El comando estándar quedó bloqueado antes de cargar las pruebas al intentar abrir un socket en `127.0.0.1`. `flutter analyze` informó 0 errores, 0 advertencias y 27 avisos conocidos de Material. Pasaron el conversor KML, `git diff --check` y la compilación aislada de Kotlin para Android.
- Revisión visual. Ocho [capturas Flutter aisladas](/tmp/potro-3b3-capturas/comparativa.jpg) con la respuesta archivada de 414 m, 5 min y 10 maniobras. En el escenario de 390 × 600 dp se midieron 140 dp para la vista previa minimizada y 124 dp para el guiado minimizado. La revisión independiente confirmó que aparecen los botones completos de cálculo y guiado, el acceso a las instrucciones y el resumen correcto al minimizar. Las capturas muestran la interfaz Flutter con una superficie de mapa de prueba. ADB no pudo abrir su socket y no se encontró una sesión DTD para recargar. Quedan pendientes la cámara, los estilos, los marcadores, el GPS y la accesibilidad en Android e iOS. Las fases 3A y 3B permanecen abiertas.

Para confirmar en Ubuntu:

```bash
flutter test test/features/mapa/presentation/exploracion_movil_test.dart --name 'una ruta minimizada|mantiene la búsqueda con teclado'
flutter analyze
flutter test
python3 tools/kml_a_geojson.py --check
git diff --check
```

Usa los comandos de [ROUTING_ENGINE.md](ROUTING_ENGINE.md#fase-3b1--espacios-cobertura-y-ubicación) para ejecutar Valhalla y la app en el emulador. Centra la ubicación, calcula la ruta, desplaza el mapa y minimiza o expande la hoja. Envía otra posición al emulador con `adb -s emulator-5554 emu geo fix -98.6838013473 19.9801337403` y verifica que se mueve el caballo sin mover la cámara ni el origen de la ruta previa. Comprueba «Volver a calcular», cambia el estilo y lleva la app a segundo plano. Usa TalkBack o VoiceOver para recorrer ambas variantes compactas y el selector al 200 %.

## Fase 3C.1 · Investigación y decisión sobre navegación offline

- Se documentaron la API nativa, las dependencias, la compatibilidad móvil pendiente, los presupuestos y el plan de prueba en [NAVEGACION_OFFLINE.md](docs/arquitectura/NAVEGACION_OFFLINE.md). Se verificaron el tar indexado de 30 720 bytes y las sondas HTTP archivadas, incluida la ruta técnica de 414 m hacia Biblioteca.
- Para 3C.2 se propone probar Valhalla Mobile 0.6.6 por canales de plataforma, primero en Android arm64 sin red. Quedan por verificar la revisión del motor en los binarios, la paridad de tiles, Android con páginas de 16 KB y la viabilidad en iOS. El paquete Swift exige iOS 16.4 y el proyecto declara 15.0. Si el binario publicado bloquea la adopción, se evaluará Valhalla 3.9.3 con ABI C y Dart FFI.
- El inventario de Ubuntu confirmó NDK r28c y CMake 3.22.1, con 12 GiB libres y el swap prácticamente ocupado. ADB y Docker quedaron bloqueados por sus sockets en el sandbox. La fase fue documental, sin compilación ni ejecución de un motor móvil. La verificación de cartografía y accesos de la fase 3A continúa pendiente.

## Fase 3C.2 · Prueba Android abierta

- Se verificó el SHA-256 del tar 3.9.3 de 30 720 bytes con tres tiles e índice. Valhalla Mobile 0.6.6 apunta a upstream 3.9.2. Su capacidad para leer el grafo de referencia sigue pendiente.
- Se implementó el verificador independiente en [poc_mobile](tools/routing/poc_mobile/README.md) y se comprobaron cuatro casos con fixtures sintéticas de ABI, alineación y grafo. Maven Central quedó bloqueado por DNS en el sandbox y ADB por permisos de socket. La app, el APK, la inicialización, las sondas offline y los perfiles de rendimiento se detuvieron en el punto de control previo al prototipo.
- El siguiente paso era inspeccionar el POM y AAR exactos en Ubuntu mediante los comandos de [prevalidación](tools/routing/poc_mobile/README.md#artefactos-y-toolchain).

### Continuación 3C.2 · Puente Android y validación local

- Con los artefactos aportados se verificaron los hashes, el POM, la API Kotlin/JVM y la alineación ELF de ARM64 y x86_64. El verificador fuerza `LC_ALL=C` y preserva los diagnósticos de readelf. El prototipo Flutter/Kotlin independiente usa el tar privado, las sondas archivadas, errores diferenciados y 30 mediciones calientes. Los comandos y el formato de informe están en el [README del PoC](tools/routing/poc_mobile/README.md).
- Pasaron el análisis, seis pruebas Python, cinco comprobaciones Dart directas, la compilación aislada del puente y la conversión D8 del AAR con Java 17. Flutter test, Gradle y ADB quedaron bloqueados por el sandbox. Un stripping diagnóstico redujo el ELF ARM64 de 133 191 576 a 7 593 200 bytes, pendiente de verificar en el APK.
- La fase permanece abierta hasta compilar, medir el APK y demostrar las tres rutas del tar 3.9.3 en un teléfono Android sin conexión. El prototipo no modifica la app principal.

### Consolidación 3C.2 · Viabilidad aprobada en emulador

- Se verificaron los archivos locales de evidencia. Android 14 x86_64, API 34 y páginas de 4096 bytes ejecutó Valhalla Mobile 0.6.6 (núcleo 3.9.2) con el tar 3.9.3. El informe registra modo avión y el APK del PoC carece de permiso Internet. `offline-evidence.txt` contiene solo el encabezado. Wi-Fi desactivado y ausencia de red predeterminada también fueron reportados por el desarrollador.
- El comparador volvió a confirmar paridad HTTP en geometría, maniobras, distancia, duración y extremos. Resultados de las sondas: 414 m / 292,401 s / 10, 308 m / 217,432 s / 4 y 1 609 m / 1 136,329 s / 3. El ajuste de Biblioteca de 20,99 m queda pendiente de corrección cartográfica.
- Inicialización de 422,550447 ms y primera ruta de 498,083813 ms desde el inicio. Treinta consultas calientes, con p50 de 0,675311 ms y p95 de 3,542542 ms. El incremento entre el PSS inicial y el externo final fue de ~41,09 MiB. El APK ARM64 añadió ~8,69 MiB respecto a su base. Ambos APK pasaron la inspección ELF y ZIP de 16 KB. Sigue pendiente ejecutar en ARM64 físico y con páginas de 16 KB.
- Cinco negativos esperados. `no_route` se omitió por falta de puntos adecuados. `graph_incompatible` prueba metadatos. El desarrollador confirmó compilación con Java 17, seis pruebas Python, cinco Flutter y análisis limpio del PoC. Persiste su aviso de migración a Built-in Kotlin. [Registros completos](docs/arquitectura/NAVEGACION_OFFLINE.md#10-resultados-consolidados-de-3c2).

## Fase 3C.3 · Cierre funcional en emulador Android

- El desarrollador validó ambos APK en Android 14 x86_64. Offline calculó las rutas de 414 m y 308 m con el servidor detenido y el emulador sin red. HTTP superó las comprobaciones de regresión (9/9), indisponibilidad (6/6) y recuperación sin reinicio (4/4). HTTP sigue siendo predeterminado. El modo offline es explícito y la app conserva `INTERNET` para Mapbox y Supabase.
- El desarrollador reportó 89/89 con `TMPDIR="$HOME/.cache/potro-flutter-tmp" flutter test --concurrency=1`, y 27 observaciones informativas sin errores ni advertencias con `flutter analyze`. También ejecutó las comprobaciones KML/GeoJSON y Git. La compilación local pasó con la corrección de AGP 9.3.1 que entrega el directorio de assets como `File` y conserva la dependencia de preparación. Se mantiene esa solución y queda evaluar la Variant API.
- En este cierre se verificaron directamente los hashes, tamaños, permisos, alineación ZIP y contenidos de ambos APK, incluido el tar 3.9.3. Pasaron el comparador del PoC, sus seis pruebas Python, KML/GeoJSON, `git diff --check` y `dart analyze` (27 informativas, sin advertencias ni errores). La ejecución dirigida de Flutter quedó bloqueada por el directorio de caché del SDK montado en solo lectura. Los APK ya generados sirvieron como evidencia, sin recompilar ni repetir la ejecución en el emulador.
- El entorno del desarrollador presentó cuota insuficiente en `/tmp`, poco almacenamiento interno en el emulador y en SSD, procesos de prueba residuales y presión de swap. El directorio temporal alternativo, la instalación limpia y el reinicio permitieron completar las pruebas. El desarrollador reportó 9,1 GiB de RAM disponible, swap libre y 7,8 GiB en raíz antes de iniciar el emulador.
- La auditoría conservó el código y la corrección Gradle existentes. El cierre cubre el emulador validado. Siguen pendientes ARM64 físico, ejecución real de 16 KB, distribución y pruebas prolongadas. La fase 3C.4 queda sin iniciar. [Configuración reproducible, matriz de evidencias y pendientes](ROUTING_ENGINE.md#fase-3c3--motor-android-offline-experimental).
