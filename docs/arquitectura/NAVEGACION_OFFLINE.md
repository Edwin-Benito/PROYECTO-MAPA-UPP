# Navegación offline · Decisión de fase 3C.1

**Decisión del 28 de noviembre de 2026.** Probar Valhalla embebido mediante canales de plataforma y los binarios publicados por Valhalla Mobile 0.6.6. Empezar con Android arm64 y el grafo provisional. La aceptación requiere comprobar el binario, la compatibilidad del grafo y el funcionamiento en dispositivos Android e iOS. El mínimo de iOS del proyecto sigue siendo 15.0.

## 1. Estado del proyecto al iniciar 3C.1

- `RoutingService.calcular(origen, destino)` ya admite GPS o acceso de edificio y devuelve geometría `LatLng`, metros, duración y maniobras con texto y tipo. `ruta_viewmodel.dart` resuelve accesos, valida la vigencia del GPS, descarta respuestas obsoletas y gestiona el guiado manual. El punto de sustitución es `routingServiceProvider` en `valhalla_routing_service.dart`.
- El adaptador HTTP serializa `lat` y `lon`, `pedestrian`, `kilometers`, `es-ES` y `search_cutoff: 50`. Valida coordenadas y cobertura, normaliza errores y decodifica Polyline6. Su cobertura se fija hoy mediante SHA-256 del PBF y envolvente WGS84. `OfflineDatabase` contiene nodos y aristas del esquema anterior. Para el prototipo basta un archivo de tiles con una configuración local y `path_provider`, que ya figura en `pubspec.yaml`.
- La imagen Linux fijada en `routing/valhalla/image` genera y sirve el grafo 3.9.3. Se comprobaron localmente 18 125 bytes de PBF, tres tiles con 20 952 bytes según métricas, y un tar de 30 720 bytes con `index.bin`. El SHA-256 del tar observado es `3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358`. La cartografía de JOSM y la verificación de accesos continúan en fase 3A. Véase [ROUTING_ENGINE.md](../../ROUTING_ENGINE.md).

## 2. Hallazgos y fuentes

| Evidencia | Resultado e implicación |
| --- | --- |
| [Valhalla 3.9.3, commit 5c7f918](https://github.com/valhalla/valhalla/releases/tag/3.9.3), [actor.h](https://github.com/valhalla/valhalla/blob/3.9.3/valhalla/tyr/actor.h), [actor.cc](https://github.com/valhalla/valhalla/blob/3.9.3/src/tyr/actor.cc) | `valhalla::tyr::actor_t` acepta configuración Boost Property Tree. `route()` consume una solicitud JSON y devuelve la respuesta nativa en JSON. Puede ejecutarse dentro del proceso, con lectura del grafo, correlación, cálculo y narración. El actor contiene trabajadores mutables y admite una función de interrupción en C++. |
| [CMake 3.9.3](https://github.com/valhalla/valhalla/blob/3.9.3/CMakeLists.txt), [módulos](https://github.com/valhalla/valhalla/blob/3.9.3/src/CMakeLists.txt) | El código apunta a C++20 y CMake ≥ 3.15. La configuración base requiere Boost ≥ 1.71, zlib, Threads, pkg-config y Protobuf con `protoc` de host y biblioteca del destino compatible. Usa cabeceras incluidas como RapidJSON, date y unordered_dense. En compilación cruzada hay que aislar cabeceras y bibliotecas de destino del host. |
| [Opciones de compilación 3.9.3](https://github.com/valhalla/valhalla/blob/3.9.3/CMakeLists.txt) | Para una variante embebida, probar `ENABLE_SERVICES`, `ENABLE_HTTP`, `ENABLE_TOOLS`, `ENABLE_DATA_TOOLS`, `ENABLE_PYTHON_BINDINGS`, `ENABLE_NODE_BINDINGS`, `ENABLE_TESTS`, `ENABLE_GEOTIFF` y `ENABLE_LZ4` en OFF. Así quedan fuera del objetivo prime_server, CURL, los generadores con SQLite/SpatiaLite, LuaJIT, GEOS y OpenSSL, y los formatos opcionales asociados. Conservar los módulos que requiere `actor_t`. El perfil peatonal se selecciona por solicitud. CMake no expone un objetivo exclusivamente peatonal y cualquier reducción adicional exige inspección de enlace y pruebas. |
| [Valhalla Mobile 0.6.6](https://github.com/Rallista/valhalla-mobile/releases/tag/0.6.6), [API y código](https://github.com/Rallista/valhalla-mobile/blob/0.6.6/README.md), [Maven Central](https://central.sonatype.com/artifact/io.github.rallista/valhalla-mobile) | Integración comunitaria mantenida, con AAR/JNI y paquete Swift/XCFramework estático. Ambas plataformas ofrecen solicitudes sin tipar y JSON de ruta. El mínimo Android declarado es API 24. El manifiesto Swift fija iOS 16.4 y SHA-256 del XCFramework. El AAR tiene un [problema reportado de dependencias de compilación](https://github.com/Rallista/valhalla-mobile/issues/122). Confirmar versiones de modelos y Moshi a partir de los metadatos del artefacto. [Manifiesto Swift](https://github.com/Rallista/valhalla-mobile/blob/0.6.6/Package.swift) · [Scripts de compilación](https://github.com/Rallista/valhalla-mobile/blob/0.6.6/build.sh). |
| [Submódulo del wrapper](https://github.com/Rallista/valhalla-mobile/blob/0.6.6/.gitmodules), [cambio previo a 3.9.1](https://github.com/Rallista/valhalla-mobile/pull/114), [lector de tiles 3.9.3](https://github.com/valhalla/valhalla/blob/3.9.3/src/baldr/graphreader.cc) | El wrapper declara un submódulo de Valhalla. La revisión exacta compilada en sus binarios 0.6.6 todavía debe verificarse. El tag del wrapper no identifica la versión del motor. El lector 3.9.3 admite directorio o tar indexado, pero queda pendiente comprobar el formato binario, la configuración y la paridad con el mismo tar en cada ABI. No se identificaron binarios móviles oficiales de upstream para 3.9.3 en las publicaciones consultadas. |

**Viabilidad.** Los scripts del wrapper son evidencia de un camino de compilación cruzada Android/iOS. La compilación exacta de 3.9.3 con el NDK disponible y con iOS 15 sigue siendo una hipótesis. En una compilación propia, conservar el tag, toolchain y versiones de dependencias. El grafo se seguirá generando en Linux y el motor móvil solo lo leerá.

## 3. Comparativa y matriz de decisión

Plazos estimados para un desarrollador tras disponer de los entornos. Las cifras corresponden al prototipo, salvo cuando se indica endurecimiento. Tamaño y memoria móviles siguen pendientes de medición.

| Alternativa | Tiempo y complejidad | Tamaño, memoria y rendimiento | Instrucciones, restricciones y accesibilidad | Actualización, mantenimiento y riesgo |
| --- | --- | --- | --- | --- |
| A. Valhalla 3.9.3 con ABI C y Dart FFI | 3–5 días si el enlace cruzado resulta directo. Un adaptador Dart y dos empaquetados móviles. | Motor C++ y caché equivalentes a B. El ABI evita la capa de modelos Kotlin/Swift. Evaluar símbolos, copia de JSON y RAM en un isolate. | Narrativa y costes Valhalla. Mejor punto de partida para paridad con el servidor. | Control de versión y objetivo iOS. El proyecto asume CMake, dependencias, enlace, firma y actualizaciones. MIT y licencias transitivas. |
| B. Valhalla Mobile con canales | 1–2 días para una primera prueba de rutas si el AAR y SwiftPM se resuelven. Puentes Kotlin y Swift pequeños. | Mismo tipo de motor C++ y memoria del grafo. Una llamada con JSON por cálculo. Medir el coste del wrapper antes de optimizarlo. | Conserva narrativa y restricciones Valhalla. Validar opciones y compatibilidad de tiles contra el binario publicado. | Menor carga de compilación. Riesgos concretos en iOS 16.4, versión del núcleo, dependencias del AAR y ELF de 16 KB. MIT y licencias transitivas. |
| C. A* o Dijkstra en Dart | Exploración viable en días. Semanas para extracción, correlación, restricciones, instrucciones y cobertura con calidad de producto. | Para un campus se espera un grafo pequeño y búsqueda rápida. Un isolate limita el impacto visual. Medir representaciones compactas y evitar copias del grafo. | Requiere costes, barreras, escaleras, sentidos, cruces, niveles, restricciones de giro y maniobras propios. La accesibilidad depende de atributos verificados y validación de campo. | Elimina la compilación nativa. Duplica semántica con HTTP y exige mantener exportador y pruebas. Código propio, ODbL para la base derivada según sus condiciones. |
| D. Organic Maps | Hay evidencia de navegación peatonal offline en Android e iOS como aplicación. No se identificó un SDK de routing independiente mantenido para integrar en Potro Mapa. | Tamaño y memoria de una extracción del motor desconocidos. Implica evaluar su pipeline y formato MWM. | Dispone de rutas peatonales. Modelos y comportamiento distintos de Valhalla, con pruebas propias de restricciones y accesibilidad. | Coste alto de extracción y actualización. Código Apache 2.0, datos con términos propios. [Proyecto y licencias](https://github.com/organicmaps/organicmaps) · [Compilación](https://github.com/organicmaps/organicmaps/blob/master/docs/INSTALL.md). |

Puntuación orientativa de 1 a 5. Los controles de ABI, SO y paridad son condiciones de aceptación independientes de la puntuación.

| Opción | Tiempo y mantenimiento 35 % | Paridad y restricciones 30 % | Riesgo móvil 25 % | Coste de recursos 10 % | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| A. FFI propio | 2 | 5 | 3 | 3 | 3,25 |
| B. Canales con binarios | 5 | 4 | 2 | 3 | **3,75** |
| C. Dart | 2 | 2 | 5 | 5 | 3,05 |
| D. Organic Maps | 1 | 2 | 2 | 2 | 1,65 |

## 4. Arquitectura y actualización de datos

1. Mantener `RoutingService`. Después de validar el prototipo independiente, inyectar por Riverpod un segundo adaptador. Usar el mismo contrato de solicitud y decodificación para comparar ambos transportes, extrayendo el códec existente con pruebas de paridad cuando se integre. Reutilizar la resolución de accesos, la vigencia de GPS y el control de respuestas obsoletas. La vista recibe el mismo resultado para pintar y guiar.
2. El puente abre un actor por versión activa, valida límites y ejecuta en una cola nativa de trabajo serial. Usar la API JSON sin tipar verificando que preserve opciones, forma y campos de maniobra. Traducir errores nativos a `ErrorRuta`, manteniendo diferencias entre datos ausentes, incompatibles, fuera de cobertura y sin camino con códigos internos. Liberar el actor al apagarlo o cuando termine su última solicitud. Si se cancela desde Flutter, consumir la respuesta sin publicarla. Un timeout del puente no libera un actor ocupado y solo se implementa interrupción cooperativa si la API concreta la soporta.
3. Desactivar las fuentes de tiles remotos en la configuración local. Elegir local o HTTP explícitamente al componer el proveedor. Un fallo de ruta local conserva su diagnóstico y no envía GPS por red automáticamente. Para paridad, usar mismo artefacto, versión del motor siempre que sea posible, perfil, límites, idioma, correlación y casos de prueba. Si las versiones difieren, registrar la diferencia y exigir evidencia de compatibilidad antes de publicar los datos.
4. Manifestar `graphId`, `schemaVersion`, versión del constructor y lista de motores probados, hash y tamaño del tar, hash del PBF, cobertura, fecha, versión del perfil y procedencia/licencia. El grafo provisional del prototipo se copia a un directorio privado. Para actualizaciones posteriores, descargar solo datos por HTTPS, verificar un manifiesto firmado y SHA-256 contra ese manifiesto. Validar el tamaño, abrir el grafo y repetir una ruta de control en un directorio temporal del mismo volumen.
5. Publicar un directorio inmutable de versión y reemplazar atómicamente el indicador de versión activa mediante renombrado en el mismo sistema de archivos. Usar un único escritor, conservar la última versión sana y hacer que cada solicitud retenga su versión hasta terminar. En arranque, validar el indicador y recuperar la anterior si es necesario. Probar interrupción antes y después del cambio y recuperación. Versionar por separado grafo y perfil, sin usar las tablas antiguas de SQLite.
6. Preparar perfiles adicionales como opciones versionadas. El tipo `wheelchair` de Valhalla modifica valores por defecto como penalización de escalones. La aptitud de una ruta exige datos y pruebas de bordillos, escalones, superficie, pendiente y continuidad. [Opciones peatonales](https://valhalla.github.io/valhalla/api/route/api-reference/#pedestrian-costing-options).

## 5. Entorno, requisitos y límites

| Lugar | Inventario y comprobaciones pendientes |
| --- | --- |
| Ubuntu local | Ubuntu 26.04.1, x86_64, 12 CPU lógicas, 14 GiB de RAM visibles, 4,4 GiB disponibles al medir, swap de 4 GiB prácticamente ocupado y 12 GiB de espacio libre en el volumen del repo. Flutter estable 3.50.0 por metadatos del SDK, Dart 3.14.0 por binario directo, GCC/G++ 15.2, Ninja 1.13.2, pkg-config y Osmium 1.19.0 disponibles. `protoc` no apareció en PATH. Docker cliente 29.9.1. El sandbox bloqueó su socket y el de ADB, además de la escritura de caché del lanzador Flutter. |
| Android | SDK 34/35/36, Build Tools 36.0.0, AGP 9.3.1, Gradle 9.5.0, API 24/36 para mínimo/objetivo, NDK r28c `28.2.13676358` con Clang 19.0.1 y CMake 3.22.1 en el SDK. JVM visible 25, objetivo de bytecode Java/Kotlin 17. Comenzar con `arm64-v8a` en teléfono. `x86_64` sirve para el emulador API 34 disponible. Comprobar las ABI efectivamente empaquetadas en el AAR y limitar las de distribución a las soportadas por todas las dependencias. [Toolchain NDK](https://developer.android.com/ndk/guides/cmake). |
| Android 16 KB | r28 y posteriores alinean ELF a 16 KB por defecto al compilar. Inspeccionar cada `.so` del APK, incluidas dependencias precompiladas, verificar alineación del ZIP y ejecutar en entorno con `getconf PAGE_SIZE` igual a 16384. Revisar también supuestos de mmap y tamaño de página. El emulador API 34 sirve para integración normal. [Android 16 KB](https://developer.android.com/guide/practices/page-sizes). |
| macOS/iOS | Xcode y SDK de Apple para compilar, firmar y probar. Separar arm64 de dispositivo y arm64 de simulador. Añadir x86_64 de simulador solo si se necesita. El Swift Package publicado exige 16.4 y el Runner declara 15.0. Evaluar 16.4 en un proyecto descartable. Conservar iOS 15 en Potro Mapa requiere demostrar un binario compatible con 15 o una decisión explícita de producto sobre el mínimo. [XCFramework](https://developer.apple.com/documentation/xcode/creating-a-multi-platform-binary-framework-bundle). |

**Tamaño y memoria.** El XCFramework comprimido publicado ocupa 21,4 MB y agrupa variantes, por lo que sirve como referencia de descarga. Como presupuesto provisional, reservar hasta 20 MiB adicionales de distribución por dispositivo y hasta 50 MiB adicionales de memoria de proceso para la prueba. Son límites de evaluación, no mediciones del motor. El grafo inicial es de 30 KiB. Reservar disco para dos versiones y una descarga temporal, y medir de nuevo tras JOSM. Usar un actor, un único cálculo en curso y una caché acotada. La configuración de laboratorio tiene un máximo de caché de 1 000 000 000 bytes, que no es una medida de RAM y debe ajustarse para móvil. [Artefacto publicado](https://github.com/Rallista/valhalla-mobile/releases/expanded_assets/0.6.6) · [GraphReader](https://github.com/valhalla/valhalla/blob/3.9.3/src/baldr/graphreader.cc).

**Distribución.** Fijar dependencias y registrar SHA-256, revisiones exactas, licencias transitivas y avisos MIT del motor y del wrapper. Distribuir los datos por separado del binario firmado, con atribución a OpenStreetMap contributors y la licencia ODbL. Revisar las obligaciones de oferta de la base derivada y la procedencia de las ediciones de JOSM antes de publicar. El actualizador solo descarga cartografía, conforme a las restricciones de Apple sobre código descargable. [MIT de Valhalla](https://github.com/valhalla/valhalla/blob/3.9.3/COPYING) · [MIT de Valhalla Mobile](https://github.com/Rallista/valhalla-mobile/blob/0.6.6/LICENSE) · [ODbL y atribución](https://www.openstreetmap.org/copyright) · [App Review 2.5](https://developer.apple.com/app-store/review/guidelines/#software-requirements).

## 6. Prueba de concepto para 3C.2

Crear un proyecto independiente `tools/routing/poc_mobile/` con `lib/main.dart`, un cliente `MethodChannel`, un puente Kotlin y un test de integración. Preparar `tools/routing/poc/compare.py` cuando existan respuestas Android que comparar. El prototipo copia `tiles.tar`, la configuración local y solicitudes técnicas al sandbox. Mantener binarios y datos locales fuera del control de versiones. Dependencias previstas: AAR 0.6.6 con POM verificado y herramientas ya disponibles. Swift e iOS se evaluarán en una intervención posterior.

Comandos previstos, desde la raíz y luego dentro del proyecto de prueba una vez creado. El paso Android inicial usa el teléfono, con el emulador apagado.

```bash
sha256sum routing/data/graph/tiles.tar routing/data/extract/upp.osm.pbf
tar -tf routing/data/graph/tiles.tar
cd tools/routing/poc_mobile
flutter pub get
flutter test test/
flutter build apk --profile --target-platform android-arm64
adb devices -l
adb shell getconf PAGE_SIZE
adb install -r build/app/outputs/flutter-apk/app-profile.apk
adb shell dumpsys meminfo com.potromapa.routingpoc
"${ANDROID_SDK_ROOT:-$HOME/Android/sdk}/build-tools/36.0.0/zipalign" \
  -c -P 16 -v 4 build/app/outputs/flutter-apk/app-profile.apk
```

Antes de evaluar paridad, comprobar `git ls-tree 0.6.6 src/valhalla` en el repositorio del wrapper y cotejar ese commit con los metadatos de compilación del artefacto. Inspeccionar segmentos LOAD con `llvm-objdump -p`. En iOS comprobar plataforma y mínimo por variante con `xcrun vtool -show-build` sobre los binarios enlazados, y medir memoria con Instruments. Usar un botón del prototipo que ejecute en el dispositivo las solicitudes incluidas, sin depender de un ejecutor remoto. Arrancar en modo avión tras cerrar el proceso y detener el laboratorio HTTP. Usar las coordenadas técnicas archivadas, sin registrar ubicaciones personales.

| Casos de `routing/data/probes/run-3fqh13zt/` | Referencia HTTP archivada |
| --- | --- |
| `origen-edificio-candidato`, DOC-1 → BIB-01 | 414 m, 292,401 s y 10 maniobras, ajuste de destino de ~21 m |
| `origen-gps-simulado` | 308 m, 217,432 s y 4 maniobras |
| `control-red` | 1 609 m, 1 136,329 s y 3 maniobras |
| `fuera-del-extracto` | HTTP 400, código 171 en servidor. El servicio móvil debe bloquearlo por cobertura antes de invocar al actor. |
| `componente-aislado`, `segmento-foot-no` | Omitidos por falta de candidatos adecuados. Repetir cuando existan casos verificados. |

Al comparar, leer `body` de cada archivo `*.route.response.json`. Decodificar Polyline6, contrastar extremos y ajuste, superponer sobre las vías y verificar continuidad, restricciones y maniobras en español. Con el mismo motor, tar y perfil, exigir paridad en métricas a la precisión serializada y revisar cualquier cambio de camino o maniobra. Con una versión o motor diferentes, usar una diferencia > 5 % en longitud como disparador de revisión, nunca como sustituto de verificar topología, accesos y restricciones.

## 7. Aceptación, presupuesto y alternativa

- **Funcional.** Android arm64 e iOS físico calculan los tres positivos en frío y sin red. El tar ausente, corrupto o incompatible, coordenadas inválidas, fuera de cobertura y ausencia de ruta producen errores diferenciados. Repetir cálculos tras cancelar y comprobar que no publican resultados obsoletos. Los accesos institucionales pendientes quedan excluidos de producción. No contar las sondas omitidas como éxitos.
- **Recursos.** Medir un arranque frío y al menos 30 cálculos calientes por plataforma en perfil, p50/p95 con reloj monotónico. Objetivos iniciales en un teléfono de referencia: ≤ 2 s desde inicialización hasta primera ruta, p95 caliente ≤ 300 ms y ≤ 50 MiB de RAM incremental estable respecto al mismo proceso sin actor. Medir PSS con Android y huella física con Instruments por separado, con repeticiones para detectar crecimiento. Comparar distribución con un build equivalente sin motor, medir almacenamiento del paquete y comprobar ELF/ZIP y ejecución en 16 KB. Registrar máquina, ABI, SO, versiones y hash.
- **Tiempo.** Limitar B a una jornada de Android y una de macOS. Ejecutar una compilación a la vez y, si se compila C++, usar hasta dos trabajos. Reservar al menos 8 GiB libres para compilación y detenerla si vuelve la presión de swap o cae ese margen. Registrar el bloqueo concreto si falta el Mac, el artefacto, la ABI o la compatibilidad del grafo.
- **Alternativa.** Si las limitaciones del wrapper impiden aceptar B, intentar A con Valhalla 3.9.3 y un máximo inicial de tres jornadas adicionales. Envolver `create`, `route`, `free_result` y `destroy` en `extern "C"`, opacar punteros, documentar propiedad de memoria y capturar excepciones en la frontera. Serializar el trabajo en un isolate sin marcar la llamada de cálculo como leaf. Empaquetar `.so` en Android y enlazar el binario firmado en Apple, preservando los símbolos C. JNI también puede invocar el mismo C++ si se conserva el puente de plataforma. [Flutter FFI](https://docs.flutter.dev/interop/bind-native-code) · [Canales de plataforma](https://docs.flutter.dev/platform-integration/platform-channels).
- Si ambas rutas nativas exceden el presupuesto, conservar HTTP y diseñar una prueba separada de C con exportación reproducible del OSM validado. Preservar nodos y vías fuente, conexiones por nodo y nivel, geometría de cada arista, sentidos, barreras, restricciones y atributos de accesibilidad. La proximidad solo sirve para correlacionar con una arista elegible, nunca para crear conectividad. Exigir instrucciones verificables y comparación topológica antes de considerar un cambio de motor.

En 3C.1 se inspeccionaron archivos, herramientas y artefactos existentes y se contrastaron las sondas archivadas. Las mediciones de compilación y ejecución nativa quedan para 3C.2.

## 8. Estado de la prueba Android en 3C.2

- La publicación candidata sigue siendo `io.github.rallista:valhalla-mobile:0.6.6`. El submódulo indicado para ese tag es `a919bb6b64d61d12f79ea5466d5cf599a39714ad`, confirmado como release upstream 3.9.2. El wrapper declara API 24 y Java 21 según la revisión previa. La JVM local informó OpenJDK 25.0.5.1. El major del bytecode y la compatibilidad con Gradle aún deben comprobarse sobre el AAR. [Commit upstream](https://github.com/valhalla/valhalla/commit/a919bb6b64d61d12f79ea5466d5cf599a39714ad) · [Publicación del wrapper](https://github.com/Rallista/valhalla-mobile/releases/tag/0.6.6).
- La incidencia upstream del AAR 0.6.6 documenta dependencias `runtime` para `valhalla-models` y `valhalla-models-config` 0.6.0 y para `moshi-kotlin` y `moshi-adapters` 1.15.1. Quedan pendientes el POM original y su resolución transitiva. [Rallista #122](https://github.com/Rallista/valhalla-mobile/issues/122).
- En el sandbox, curl devolvió `Could not resolve host: repo.maven.apache.org`. La búsqueda no encontró una copia local del AAR y ADB devolvió `could not install *smartsocket* listener: Operation not permitted`. Se aplicó la parada previa a implementar Flutter/Kotlin. El hash, ABI y ELF del AAR, el APK, la inicialización, el cálculo y las mediciones permanecen pendientes.
- Se verificó el tar 3.9.3 de referencia y se añadió un verificador de POM, AAR, bytecode, JNI y tar. La prueba local usó el tar real, casos sintéticos de ELF arm64 alineado a 16 KB y 4 KB, un AAR sintético sin arm64 y un tar alterado. Estas pruebas validan el verificador. La lectura de tiles por el motor 3.9.2 sigue pendiente. [Comandos de prevalidación](../../tools/routing/poc_mobile/README.md).

## 9. Prototipo Android implementado

- El AAR local de 133 087 041 bytes y su POM coincidieron con los SHA-256 proporcionados. `javap` confirmó `Valhalla(String configPath)`, `routeRaw(String)` y `close()`. El AAR exige compileSdk 36 y sus clases son major 65. D8 36.0.0 produjo DEX del classes.jar real con Temurin 17.0.21. El puente compiló aisladamente con Kotlin 2.3.20, el SDK Android, Flutter y el classes.jar real. El proyecto usa Kotlin 2.4.20 y un AAR local más las dependencias del POM. El árbol transitivo efectivo y la comparación con los metadatos Gradle publicados quedan pendientes por las restricciones de sockets y DNS.
- El proyecto independiente prepara assets desde el tar y las solicitudes originales. Kotlin valida el SHA-256, instala el tar en almacenamiento privado y ejecuta las llamadas en una cola serial. El manifiesto elimina el permiso Internet. Flutter guarda respuestas, informa fallos diferenciados y registra latencias y PSS. La prueba de grafo incompatible usa metadata sintética. La compatibilidad binaria entre 3.9.2 y 3.9.3 solo podrá confirmarse con las rutas reales.
- El ELF ARM64 original tiene 133 191 576 bytes y DWARF y tablas de símbolos. El NDK redujo una copia temporal a 7 593 200 bytes conservando la alineación ELF de 16 KB. Falta medir el APK real y su diferencia respecto a la variante base. Los scripts inspeccionan ambos APK y comparan geometría, extremos, maniobras y métricas del informe Android con el archivo HTTP.
- Validación local. `flutter pub get --offline` y `flutter analyze --no-pub` pasaron, junto con seis pruebas Python y cinco comprobaciones Dart directas. El comando `flutter test` quedó bloqueado al crear su socket. El build ARM64 falló en el lock de Gradle de solo lectura. La segunda vía, con Gradle directo y directorio escribible, falló al buscar una IP de escucha. ADB quedó bloqueado al crear su socket. No hay resultado de APK, inicialización, compatibilidad, rutas offline, memoria ni ejecución de 16 KB en teléfono.

La fase sigue abierta. Repetir la compilación arm64 y la prueba USB en modo avión antes de decidir la incorporación del motor. iOS 15 sigue fuera de este prototipo. [Comandos para Ubuntu](../../tools/routing/poc_mobile/README.md).

## 10. Resultados consolidados de 3C.2

**Viabilidad funcional aprobada en emulador.** Se inspeccionaron el
informe del motor, la comparación, el PSS externo, el entorno, los dos
informes de APK, el AAR, el árbol transitivo efectivo y el archivo
`offline-evidence.txt`. El informe registra un emulador x86_64 con
Android 14, API 34, páginas de 4096 bytes y modo avión activo. La
inspección del APK confirmó la ausencia del permiso Internet.
`offline-evidence.txt` solo contiene su encabezado. La ausencia de red
predeterminada activa y el Wi-Fi desactivado corresponden al registro
comunicado por el desarrollador. El modo avión y la falta de permiso sí
se verificaron en los artefactos locales.

Valhalla Mobile 0.6.6, basado en 3.9.2, calculó las tres rutas con el tar
3.9.3 de 30 720 bytes. Se volvió a ejecutar el comparador contra las
respuestas HTTP archivadas. Coincidieron las geometrías, maniobras,
distancias, duraciones y extremos de las tres sondas.

| Sonda | Distancia | Duración | Maniobras |
| --- | ---: | ---: | ---: |
| `origen-edificio-candidato` | 414 m | 292,401 s | 10 |
| `origen-gps-simulado` | 308 m | 217,432 s | 4 |
| `control-red` | 1 609 m | 1 136,329 s | 3 |

El ajuste de Biblioteca de 20,99 m requiere corrección cartográfica.
Los cinco casos negativos esperados fueron grafo ausente, corrupto o
incompatible por metadatos, coordenada inválida y punto fuera de
cobertura. `no_route` quedó omitida por falta de puntos adecuados.
El caso de incompatibilidad solo evalúa rechazo de metadatos.

| Medición | Resultado |
| --- | ---: |
| Inicialización | 422,550447 ms |
| Primera ruta desde el inicio | 498,083813 ms |
| 30 consultas calientes, p50 / p95 | 0,675311 / 3,542542 ms |
| PSS antes / después de inicializar | 103 140 / 133 861 KiB |
| PSS después de las sondas | 140 818 KiB |
| PSS antes / después del benchmark | 142 143 / 144 047 KiB |
| PSS externo final / incremento respecto a la lectura inicial | 145 217 KiB / ~41,09 MiB |
| APK ARM64 base / motor / incremento | 23 569 554 / 32 681 984 / 9 112 430 bytes (~8,69 MiB) |
| Biblioteca ARM64 empaquetada | 7 593 200 bytes |
| APK x86_64 / biblioteca empaquetada | 34 336 756 / 7 974 584 bytes |

Los APK del PoC ARM64 y x86_64 pasaron las comprobaciones estáticas ELF y
ZIP para 16 KB. El desarrollador confirmó build con Java 17, seis pruebas
Python, cinco Flutter y análisis limpio del PoC. Esta intervención repitió
las seis de Python, el comparador y la comprobación ZIP sobre ambos APK.
La advertencia de migración a Built-in Kotlin corresponde al PoC. Las
mediciones aplican al emulador y al APK independiente. Quedan pendientes
el teléfono ARM64, ejecución real con páginas de 16 KB e iOS.

## 11. Decisión e integración 3C.3

Se adopta Valhalla Mobile 0.6.6 como candidato offline de Android mediante
Kotlin y un MethodChannel. La app principal sigue usando Valhalla HTTP de
forma predeterminada y permite seleccionar offline explícitamente para
comparar y validar. El servicio comparte el contrato y el parser con
HTTP. La variante experimental genera assets a partir del grafo
verificado e instala el tar en almacenamiento privado sin tiles remotos.
El desarrollador validó la app principal en Android 14 x86_64 con ambos
motores. El cierre funcional de 3C.3 se limita a ese entorno. El tar fijo se
verifica antes de abrirlo. La prueba de incompatibilidad disponible
comprueba metadatos y la compatibilidad binaria demostrada se limita al
grafo usado en las rutas de referencia. Se mantiene la excepción debug
para dos candidatos de acceso. Las restricciones de producción aún
requieren una comprobación funcional sin la bandera de laboratorio.

Quedan pendientes ARM64 físico, ejecución real de 16 KB y las mediciones
controladas y prolongadas. iOS conserva su objetivo de 15.0. La
integración nativa requiere evaluar en macOS/Xcode el mínimo de 16.4 del
paquete Swift. La gestión versionada, la activación de actualizaciones y
el rollback siguen en 3C.4. Consulta los comandos, la matriz de
trazabilidad y las mediciones debug de la app principal en
[ROUTING_ENGINE.md](../../ROUTING_ENGINE.md#fase-3c3--motor-android-offline-experimental).

## 12. Repositorio Android de grafos · 3C.4

### Contrato de distribución

El manifest es JSON UTF-8 estricto con tamaño máximo de 8192 bytes. Se
rechazan campos desconocidos, repetidos, omitidos y con tipos incorrectos.
La distribución contiene tres archivos de nombre fijo: `manifest.json`,
`manifest.sig` y `tiles.tar`. El paquete incluido en el APK contiene
manifest, tar y configuración del motor. El cliente no descarga
configuración ni usa URLs o nombres proporcionados por el manifest.

| Campo | Valor o formato |
| --- | --- |
| `schema` y `graph_id` | Entero `1` y cadena `potro-campus`. |
| `version` | Entero monotónico entre 1 e Int.MAX_VALUE. La v1 identifica el tar reproducido en el PoC. |
| `engine`, `generator` | `valhalla` y `3.9.3`. |
| `wrapper`, `native`, `profile` | Compatibilidad admitida con wrapper 0.6.6, núcleo 3.9.2 y perfil `pedestrian`. Se comprueba esta combinación y se ejecuta una sonda nativa antes de activar. |
| `bbox` | Oeste, sur, este y norte en WGS84. Números finitos, rangos geográficos válidos y área positiva. |
| `artifact` | Objeto con `name: tiles.tar`, `size` en bytes (512 a 64 MiB, múltiplo de 512) y `sha256` hexadecimal en minúsculas. |
| `key_id` | Identificador ASCII de 1–32 caracteres, empezando por letra minúscula. `apk` está reservado al manifest confiado por empaquetado y hash fijado. La clave de laboratorio usa `lab`. |
| `probe` | `from` y `to`, dos pares distintos [lon, lat] dentro de la envolvente. La v1 toma la sonda archivada `control-red`. |

La firma separada es **ECDSA P-256 con SHA-256**, ASN.1 DER binario de
hasta 80 bytes sobre *todos* los bytes exactos de `manifest.json`,
incluido su salto final cuando exista. La clave pública es SPKI DER de
curva P-256. Android verifica con JCA `SHA256withECDSA`, disponible
desde API 11. El proveedor estándar de Ed25519 exige API 33, mientras
Potro Mapa admite API 24. P-256 con firma DER es interoperable con
CryptoKit para una futura implementación. [Android Signature](https://developer.android.com/reference/java/security/Signature)
· [Apple CryptoKit](https://developer.apple.com/documentation/cryptokit/p256/signing/ecdsasignature/derrepresentation).

El conjunto de confianza se asocia a identificadores controlados por
la aplicación. Actualmente solo se admite la clave de laboratorio
provisionada explícitamente como asset del source set debug. El
binario comprueba también `FLAG_DEBUGGABLE`. La producción carece de
clave autorizada y mantiene deshabilitada la distribución. Para una
rotación de producción futura, publicar primero en la app la nueva
clave pública junto con la anterior, asignar un nuevo identificador,
firmar versiones crecientes con la nueva clave y retirar la anterior
cuando los grafos retenidos se hayan sustituido o exista un plan de
recuperación. La app jamás recibe claves del servidor. Las claves
privadas quedan fuera del APK, Git y del directorio servido.

### Persistencia y recuperación

Kotlin es la autoridad sobre el almacén y el actor. El directorio
`noBackupFilesDir/routing_offline/` contiene `state.json`, el último
estado anterior en `state.backup`, los directorios `versions/vN/` y
`staging/`. Quedan protegidos v1, la versión activa y la anterior.
La descarga usa un candidato adicional, comprueba espacio para el
artefacto más 8 MiB y rechaza el crecimiento cuando quedan más de tres
entradas retenidas. Las carpetas y nombres vienen del código. Se usa
`lstat` para no seguir enlaces inesperados. El tar se conserva como tar
y se comprueba por streaming. La migración de 3C.3 reutiliza su copia
privada solo si coincide el hash. Retira el tar y la configuración
legados después de inicializar y comprobar una versión válida.

1. La descarga consulta y autentica el manifest antes de bajar el tar.
   Un trabajador separado descarga a staging con límites de tamaño,
   tiempos de conexión y lectura de 5 s y plazo de 3 min entre
   comprobaciones. La cancelación se observa entre lecturas y tras
   el timeout. Valida tamaño y hash, sincroniza archivos y deja el
   candidato preparado. El actor activo sigue calculando rutas.
2. En el trabajador serial, se mueve el candidato al directorio
   definitivo del mismo volumen y se vuelven a comprobar firma y hash.
   Se cierra el actor previo, se abre un único actor con configuración
   del APK y se ejecuta la sonda peatonal. Si falla, se reabre el actor
   previo. Si tampoco abre, se aplica la recuperación de arranque.
   Si JNI falla al liberar el actor, el proceso bloquea aperturas
   posteriores para evitar coexistencia incierta. Reiniciar el
   proceso recupera desde el último estado confirmado.
3. Tras la sonda, se conserva el estado previo y se confirma el nuevo
   con archivo temporal, `fd.sync()` y renombrado atómico en el mismo
   directorio. Se intenta sincronizar el directorio alrededor de los
   renombrados. Después se publica la versión y se limpian las
   obsoletas. Las rutas reportan la cobertura y la versión del actor
   que realmente calculó el resultado.
4. Al reiniciar se usa el estado confirmado. Una carpeta promovida
   antes de confirmar el estado se trata como huérfana. Si la activa
   falta o falla su verificación o sonda, se prueba la anterior y luego
   el APK. Si el estado se pierde, se recupera desde el respaldo
   verificable o el APK. En ese caso se bloquea la distribución porque
   puede haberse perdido la versión máxima confiable. La recuperación
   del grafo o estado persistente se informa en el estado programático.
5. El rollback es una acción local explícita que verifica y prueba la
   versión anterior antes de invertir las referencias. Conserva el
   máximo confirmado para rechazar versiones remotas iguales o
   inferiores, incluso después de recuperar una versión anterior.

Ante terminación del proceso, el renombrado permite observar el estado
anterior o el posterior. La escritura sincronizada reduce el riesgo de
pérdida de datos. El sistema de archivos puede rechazar `fsync` de
directorios, por lo que un corte de energía aún puede perder un
renombrado reciente. La recuperación vuelve a verificar archivos y
puede bloquear descargas si pierde el estado. El contador protege
contra repetición con almacenamiento privado intacto. Borrar datos o
restaurar manualmente el directorio privado elimina esa garantía.

Riverpod expone consulta, progreso, descarga, cancelación, activación
y rollback. Las fases son disponible, consulta, descarga, verificación,
preparado, activación, actualizado, recuperación y error. El ViewModel
rehúsa cambiar el grafo durante el guiado y conserva el candidato para
un intento explícito posterior. Al empezar un cambio invalida la ruta
en vuelo e impide comenzar otra o iniciar guiado hasta terminar. La
descarga por sí sola no invalida resultados. HTTP sigue independiente
y predeterminado, sin fallback entre motores. [Procedimiento y pruebas](../../ROUTING_ENGINE.md#fase-3c4--actualización-y-rollback-del-grafo).

### Alcance de cierre y deuda

El laboratorio en Android API 34 x86_64 comprobó la activación y el
rollback con JNI. Los manifests v1/v2 referencian el mismo tar de 30 720
bytes. La inspección del respaldo posterior al rollback confirmó v1
activa, v2 anterior y máximo 2. El respaldo contiene el estado previo
con v2 activa. No se ejecutó una restauración. Una copia local de estado
más antigua puede reintroducir un máximo inferior. Una interrupción
física de energía tampoco se ha ensayado.

La clave pública de laboratorio en `src/debug/assets` puede terminar en
el APK HTTP debug. Este APK carece del wrapper y del grafo. Release
excluye ese source set por configuración y el cargador verifica
`FLAG_DEBUGGABLE`. Queda como mejora de empaquetado limitar el asset
a offline debug. Retirar la clave de una compilación nueva afecta la
verificación de v2 y el rollback hacia ella. Mantener el par original
permite reproducir el ensayo. [Procedimiento de retirada](../../ROUTING_ENGINE.md#custodia-y-retirada-de-la-clave-de-laboratorio).

La limpieza de archivos de staging precede a la apertura del actor. Si
esa limpieza falla por E/S, el arranque puede fallar aun con un grafo
activo válido. Es un riesgo residual de disponibilidad. El aviso nativo
`staging_discarded` tampoco tiene traducción Dart y puede llegar como
`recuperacion=null`, aunque el candidato se haya limpiado. El bloqueo
de cambio durante el guiado corresponde al ViewModel. Los consumidores
deben usarlo para preparar cambios o ejecutar rollback.

La matriz del laboratorio Android API 34 x86_64 registró 14/15
aprobaciones completas (93,33 %) y 1/15 parcial (T14). El motor local
calculó rutas nuevas mediante JNI sin conectividad ni servidor HTTP.
El catálogo faltó al arrancar sin red y fue necesario reconectar
temporalmente para recuperarlo. El mapa dependió de recursos cargados
previamente. La autonomía offline integral sigue pendiente. El cierre
técnico se limita a ese laboratorio. [Matriz funcional y
validaciones pendientes](../../ROUTING_ENGINE.md#cierre-de-laboratorio-android).

## Integración funcional de 3C.5

La preparación diferida se expone como capacidad opcional del servicio de
rutas. El ViewModel prepara el motor local al pedir un cálculo válido.
Las solicitudes comparten la inicialización y el adaptador Android libera
la referencia al intento fallido para que el usuario pueda reintentar.
El estado de cálculo cubre también la espera de GPS. Un cambio de
selección, cierre o sustitución de grafo invalida las respuestas Dart en
vuelo. La cola JNI conserva la propiedad sobre los recursos nativos
hasta completar el trabajo en curso. Android cierra el canal al
desvincular el motor Flutter. La app conserva el guiado manual al volver
del segundo plano mientras el proceso siga vivo.

El motor HTTP es independiente del estado de grafo local y puede
configurarse como opción inicial en iOS sin añadir un wrapper nativo.
Requiere el endpoint HTTPS de Valhalla y la cobertura del grafo servido.
Seleccionar `offline` en iOS devuelve un error de plataforma sin
invocar el canal Android. La validación en iOS requiere macOS/Xcode.
[Validación y comandos](../../ROUTING_ENGINE.md#fase-3c5--integración-funcional).

## Auditoría consolidada de 3C.6 y camino al MVP

**3C.5 cerrada en laboratorio Android API 34 x86_64. 3C.6 abierta.**
La búsqueda de criterios originales de 3C.6 en los documentos de
enrutamiento de la copia y de la base `fb8fd13`, y en el SRS local,
no localizó una matriz propia de esta fase. Esta auditoría toma como
referencia los requisitos, límites y pendientes ya registrados. La
priorización del MVP guía el orden de trabajo. El cierre de 3C.6
requiere recuperar o confirmar sus criterios originales y comprobar
los que sigan pendientes.

### Evidencia reutilizable

| Fase | Evidencia y alcance |
| --- | --- |
| 3C.1 | Decisión y requisitos de plataforma documentados. La alternativa HTTP conserva el contrato Dart. |
| 3C.2 | PoC x86_64 aislada de la red. Tres sondas equivalentes a HTTP con wrapper 0.6.6 (núcleo 3.9.2) y tar construido con 3.9.3. ELF/ZIP de 16 KB verificados estáticamente en la PoC. |
| 3C.3 | Aplicación con JNI validada en emulador. Rutas de 414 m y 308 m con HTTP detenido. Regresión, indisponibilidad y recuperación HTTP comprobadas por el desarrollador. |
| 3C.4 | Android API 34 x86_64, 14/15 completas (93,33 %) y T14 parcial. Firma, activación, persistencia, rollback y rechazo de replay probados con el mismo tar en v1 y v2. T14 requirió reconectar para cargar catálogo. |
| 3C.5 | El desarrollador verificó F01–F12 (12/12), C01–C08 (8/8) y 103/103 con Flutter CLI. En la auditoría se verificaron los dos APK, su contenido de enrutamiento y el hash del tar empaquetado. [Evidencias del cierre](../../ROUTING_ENGINE.md#cierre-de-3c5--evidencias-del-30-de-noviembre). |

### Arquitectura y seguridad

`RoutingService` y el códec son comunes. Riverpod selecciona el motor
mediante `VALHALLA_ENGINE`. En el código actual, HTTP es el valor por
defecto y el empaquetado Android usa `valhallaOffline=off`. La directriz
del 30 de noviembre establece el nativo como motor principal del MVP
Android. El candidato de release debe seleccionar explícitamente el
binario y motor offline. HTTP queda como opción de desarrollo,
diagnóstico y compatibilidad temporal. La app no cambia de motor
automáticamente. iOS rechaza offline antes de invocar el canal Android.
La opción HTTP en iOS necesita endpoint HTTPS y límites del grafo
correctos. Compilación y ejecución quedan pendientes en macOS/Xcode,
con objetivo iOS 15. Un build HTTP de iOS constituye una entrega
conectada y queda fuera de la aceptación de autonomía offline de Android.

El adaptador reutiliza la inicialización local en curso. El ViewModel
reserva la solicitud antes del GPS y desecha resultados obsoletos.
El cierre de Flutter libera el actor en la cola JNI. La operación de
descarga de laboratorio queda fuera de la cola de cálculo. La sustitución
de grafo se serializa y el ViewModel rechaza la activación durante guiado.
La cobertura local corresponde al grafo activo. Las pruebas de repetición
y cambio de destino cubren la interfaz y la publicación de respuestas.
Quedan por medir concurrencia real y estabilidad prolongada.

El grafo vive en `noBackupFilesDir`. El repositorio autentica el manifest
sobre sus bytes exactos con ECDSA P-256, verifica SHA-256 y tamaño,
publica el estado por renombrado después de la sonda nativa y conserva
el máximo monotónico al volver a una versión anterior. Release carece
de claves de distribución. Los APK de 3C.5 tampoco contienen el DER de
laboratorio. V1 viene del APK y permanece utilizable. La referencia a
v2 en el estado persistente no acredita que pueda autenticarse sin la
clave. Siguen pendientes un corte de energía, restaurar respaldos,
`no_route` e incompatibilidad binaria real. Los casos de corrupción y
replay ya aprobados en 3C.4 conservan su alcance de laboratorio.

### Rendimiento y compatibilidad

- **PoC profile**: p95 caliente del motor 3,54 ms en x86_64, 41,09 MiB de
  incremento PSS observado en esa PoC y 8,69 MiB extra de APK ARM64. El
  APK ARM64 se inspeccionó estáticamente.
- **App debug**: en 3C.3 hubo 35,28 MiB de diferencia PSS entre sesiones
  separadas. En 3C.5 la sesión anterior al parche de cámara registró
  PSS total 508 853 KiB y RSS total 618 376 KiB sin base controlada.
  Es memoria del proceso completo incluido Flutter y Mapbox. Ambos APK
  debug de 3C.5 se muestran como 149 MiB por la composición ZIP descrita
  en el cierre.
- **Profile y release de la app**: pendientes. En un teléfono ARM64,
  medir arranques fríos sin red y al menos 30 rutas calientes en profile.
  Registrar p50/p95 de cálculo y de extremo a extremo por separado.
  Comparar PSS antes y después de inicializar el actor bajo la misma
  carga de mapa y catálogo. Medir memoria y batería en reposo y durante
  guiado, y tamaño descargado e instalado por ABI en release. Repetir con
  el grafo corregido. Referencias de evaluación: objetivo del SRS de
  cálculo ≤500 ms con hasta 5 000 nodos y 15 000 aristas, p95 caliente
  ≤300 ms y aumento estable ≤50 MiB como presupuesto del prototipo,
  mapa ≤3 s, ficha caliente ≤1 s y búsqueda p95 ≤1 s. Tener en cuenta
  páginas de 16 KB en el binario completo y en ejecución. Las pruebas
  de la PoC en x86_64 no acreditan ARM64 físico ni 16 KB reales.

### Prioridad y secuencia del MVP Android

El SRS 3.0.0 local, `DocumentosContext/Documentacion de AnteProyecto.md`,
es un borrador. AC-05, RF-MAP-003 y RNF-DIS-002 exigen mapa, búsqueda,
ficha y ruta sin conexión. RF-RUT-001 a 003 y RF-ACC-001/002 incluyen
funciones cuya aceptación requiere validar la cartografía y la
accesibilidad. El anteproyecto propone Drift, un cliente web compartido
y planos interiores interactivos. El código actual usa SQLite mediante
`sqflite`, distribuye la app cartográfica solo en móvil y conserva
indicaciones interiores textuales. Las diferencias requieren decisión
de producto para la aceptación completa del SRS.

| Prioridad | Hallazgo y acción |
| --- | --- |
| P0 · Carencia confirmada | **Fase 4.** Persistir el catálogo publicado y versionado en SQLite. Reutilizar repositorios y búsqueda. Entregar un conjunto inicial local para el primer arranque sin red y sincronizar oportunistamente con Supabase mediante transacciones que conserven el último conjunto válido y apliquen bajas. Probar arranque, búsqueda, ficha, reinicio y pérdida de red. El esquema offline existente solo cubre nodos y aristas antiguos. |
| P0 · Carencia confirmada | **Fase 5.** Garantizar cobertura cartográfica local del campus con el SDK Mapbox. Definir provisión inicial compatible con sus términos, descarga explícita y reanudable, estado de disponibilidad y recuperación. Comprobar que un arranque desconectado use recursos instalados sin depender de la caché ambiental. Si la instalación previa de recursos es indispensable, reflejarla en el alcance de entrega y validar el requisito de primer arranque. |
| P0 · Bloqueo de aceptación en dispositivo | **Rutas reales y entrega Android.** El GeoJSON actual no tiene accesos exteriores verificados habilitados. JOSM y la validación en campo deben aportar un grafo y al menos un conjunto mínimo de destinos comprobados sin `VALHALLA_TEST_ACCESS`, incluido revisar el ajuste de ~21 m en Biblioteca. Probar el APK seleccionando offline en un ARM64 físico y con el host HTTP y Supabase inaccesibles. El Gradle actual firma release con la clave debug. Configurar firma de distribución y validar la ejecución en 16 KB antes de distribuir a destinos que la requieran. |
| P0 · Riesgo para habilitar escrituras administrativas | **Panel web.** El SQL versionado permite insertar y actualizar el perfil propio sin restringir `rol_app` en esas políticas. `es_admin_o_ti()` confía en ese campo. La posibilidad de elevar privilegios depende de los permisos efectivos del entorno y no se comprobó en producción. Antes de habilitar escritura, separar el otorgamiento de roles de la edición del perfil y probar en un entorno aislado que lectores y editores no puedan asignarse permisos. Requerir MFA para roles de escritura, RLS con mínimo privilegio y bitácora inalterable. Ninguna clave de servicio en el navegador. [Esquema y políticas SQL](../modelo-datos.sql). |
| P1 · Pruebas y deuda técnica | Medir arranque, latencia, memoria, batería, almacenamiento y sesiones largas en ARM64. Completar `no_route`, incompatibilidad real, recuperación y restauración. Evaluar Variant API de Gradle cuando se trabaje en empaquetado. Validar iOS HTTP en Xcode si se incluye una entrega temporal conectada. |
| P2 · Diferible del MVP Android | Valhalla nativo en iOS, distribución remota de grafos en producción y análisis del origen de los huecos en los APK debug. La disponibilización permanente y optimización del servidor Valhalla HTTP quedan fuera de los requisitos del MVP Android. |

Para el **11 de diciembre de 2026**, objetivo provisional, iniciar fase 4
y reservar un frente de panel web separado de la app móvil. El mínimo del
panel comprende acceso institucional con MFA, alta, edición y baja lógica
de espacios con validación y trazabilidad (RF-ADM-001/002/003/005). Mantener
avisos con vigencia (RF-ADM-006) como siguiente entrega del panel. El
panel publica datos del catálogo que el móvil sincroniza al recuperar
conexión. Mantener la firma y distribución de grafos como proceso
separado. La fase 4, el panel en pruebas y la preparación de regiones
Mapbox pueden avanzar con datos actuales mientras progresa JOSM.
La aceptación conjunta requiere un arranque frío y una ruta real sin
servidor HTTP, con el catálogo y el mapa disponibles localmente, más la
validación de los accesos con el grafo definitivo.
