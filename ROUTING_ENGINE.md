# Motor peatonal · Fases 3A y 3B

## Estado

**Fase 3A abierta.** El grafo inicial funciona según las sondas archivadas en
`routing/data/probes/run-3fqh13zt/`. El extracto usa datos Geofabrik con
replicación del 26 de noviembre de 2026, 21:21 UTC, y Osmium 1.19.0.
`graph/metrics.json` registra 18 125 bytes de PBF, 3 tiles de 20 952 bytes en
total, un tar de 30 720 bytes y 1 s de construcción. La sonda técnica de GPS
dio 308 m y 217,432 s. DOC-1 → BIB-01 dio 414 m y 292,401 s, con 21 m de
ajuste en el destino. Fuera del extracto, Valhalla devolvió el código 171.
Las sondas sin candidatos adecuados quedaron omitidas.

El inventario del grafo inicial está en `routing/data/extract/coverage.json`.
La revisión de JOSM, la reconstrucción del grafo definitivo y la validación
de campo de los accesos siguen pendientes.

El laboratorio fija **Valhalla 3.9.3** (lanzamiento del 17 de noviembre de 2026)
por digest multiarquitectura. Genera y lee los tiles con esa misma imagen Linux
(amd64/arm64). El perfil de prueba es `pedestrian` con opciones de acceso
predeterminadas. El laboratorio prescinde de datos auxiliares de administración,
husos horarios, elevación y tránsito. La ejecución y el empaquetado nativos
para Android e iOS quedan pendientes. [Lanzamiento](https://github.com/valhalla/valhalla/releases/tag/3.9.3) · [Imagen oficial](https://github.com/valhalla/valhalla/pkgs/container/valhalla/1579648647?tag=3.9.3).

## Región y procedencia

El perímetro `09D9F59FCA3AD674BD20` (`CAMPUS`) tiene seis vértices. Se usó su
envolvente WGS84 con un margen aproximado inicial de 1 km por lado para
capturar accesos desde el exterior. El recorte es
`-98.6967398,19.9683862,-98.6721974,19.9913719` (oeste, sur, este, norte),
aprox. 2.57 × 2.56 km. Osmium conserva vías completas y completa relaciones
de restricción seleccionadas, por lo que puede conservar referencias más allá
del rectángulo. Antes de reducirlo, comprueba que incluya los cruces y
continuidades que usan los peatones. [Estrategias de extracción de Osmium](https://docs.osmcode.org/osmium/latest/osmium-extract.html).

La fuente de descarga es el PBF de México de Geofabrik. El archivo `latest`
cambia. Para reproducir un grafo conserva el PBF exacto, la URL, la fecha de
descarga UTC, la cabecera y el SHA-256. `prepare` registra estos datos y los
datos de cabecera/conteo del extracto. La fecha de replicación de la cabecera,
si está disponible, identifica el corte de OSM. Atribución **© OpenStreetMap
contributors**, licencia **ODbL 1.0**. Conserva esa atribución también al
distribuir los datos y revisa las obligaciones de la licencia. [Descarga de México](https://download.geofabrik.de/north-america/mexico.html) · [Licencia y atribución de OSM](https://www.openstreetmap.org/copyright).

## Ejecución en la laptop

Desde la raíz del repositorio, usa Bash, Python 3, curl, Osmium y un Docker
local operativo. Si ya tienes Conda, puedes instalar Osmium en un entorno de
usuario. Si Docker ya está instalado en modo rootless, usa su contexto.
[Paquete de Osmium](https://anaconda.org/conda-forge/osmium-tool) · [Docker rootless](https://docs.docker.com/engine/security/rootless/).

```bash
# Solo si Osmium falta y Conda está disponible
conda create -n potro-routing -c conda-forge osmium-tool=1.19.1
conda activate potro-routing

docker info
osmium --version
bash tools/routing/run.sh install
bash tools/routing/run.sh download
bash tools/routing/run.sh prepare
bash tools/routing/run.sh build
bash tools/routing/run.sh start
bash tools/routing/run.sh test
bash tools/routing/run.sh stop
```

`download` guarda el PBF nacional completo. `build` lee únicamente el
extracto y trabaja en Docker sin red. `start` publica HTTP en
`127.0.0.1:8002`. Usa `docker logs potro-valhalla` para revisar el arranque.
Para regenerar conservando el anterior, define un directorio nuevo y prepara
el mismo PBF o uno nuevo con procedencia conocida. Cada ejecución de `test`
crea su propio subdirectorio. Se pueden cambiar `ROUTING_PORT` y
`ROUTING_CONTAINER` al trabajar con varias sesiones.

```bash
export ROUTING_DATA_DIR="$PWD/routing/data/revision-2"
OSM_SOURCE_URL=https://download.geofabrik.de/north-america/mexico-latest.osm.pbf \
  bash tools/routing/run.sh prepare "$PWD/routing/data/mexico.osm.pbf"
bash tools/routing/run.sh build
```

| Salida en `routing/data/` | Contenido |
| --- | --- |
| `extract/provenance.txt`, `source-header.json`, `extract-info.json` | Procedencia, versión de Osmium, fechas disponibles, SHA-256 y características del PBF |
| `extract/coverage.json` y `coverage.geojson` | Inventario y capa para QGIS, con vías, barreras, extremos de vías, accesos y componentes candidatos |
| `graph/build.log`, `graph/metrics.json` | Registro y medidas en bytes del extracto, archivos `.gph`, tar y tiempo de construcción de tiles |
| `graph/tiles/` y `graph/tiles.tar` | Grafo desglosado y archivo indexado para el laboratorio |
| `probes/run-*/` | Solicitudes, respuestas, geometrías y resumen por caso |

## Accesos comprobados contra el KML

El conversor confirmó 31 entidades, con los identificadores y relaciones de
las cuatro colecciones del repositorio. El KML contiene cero `LineString`.
Los diez accesos caen dentro del perímetro y a 0.0–2.6 m del contorno de su
edificio asociado en el KML. Esa distancia es horizontal y aproximada.
El nivel de ocho puntos sigue sin constar. El inventario inicial registra
las distancias a segmentos OSM candidatos. La comprobación de acceso exterior
continuo sigue pendiente y los diez puntos permanecen fuera del routing normal
de la aplicación.

| ID KML | Edificio y acceso | Nivel | Longitud, latitud | m al contorno |
| --- | --- | --- | --- | ---: |
| `03259D9C5F433C3C3900` | DOC-1 · 2 | — | −98.6859739, 19.9788261 | 2.6 |
| `0820DF5981433C3CD616` | DOC-1 · 1 | — | −98.6862652, 19.9787301 | 0.1 |
| `0B18F69AFA433C3D6987` | DOC-1 · 3 | — | −98.6865659, 19.9788918 | 0.9 |
| `041D7535DC433C3DFFB3` | DOC-2 · 1 | — | −98.6840136, 19.9809654 | 0.0 |
| `016FBD72E1433C3E3B51` | DOC-2 · 2 | — | −98.6839007, 19.9812328 | 1.0 |
| `00BD124694433C3F057C` | BIB-01 · 1 | — | −98.6838013, 19.9801337 | 1.4 |
| `076CDFBE37433C3FB154` | BIB-01 · zona 1 | 2 | −98.6838216, 19.9804700 | 0.3 |
| `05BBC663A9433C40A770` | BIB-01 · zona 2 | 2 | −98.6836256, 19.9803982 | 0.7 |
| `023263CE98433C4251AB` | Cafetería 1 | — | −98.6846428, 19.9794185 | 0.9 |
| `0C8F5E79D3433C43972E` | Cafetería 2 | — | −98.6866815, 19.9790044 | 0.6 |

El informe compara la distancia geométrica a vías candidatas y a nodos
`entrance` cartografiados. Sus componentes se basan en nodos OSM compartidos,
sin resolver permisos, niveles o barreras. Al revisar la cobertura, localiza
en QGIS los caminos y banquetas interrumpidos, las escaleras, las vías que
cruzan el perímetro y los puntos donde una puerta cercana carece de conexión
confirmada con la vía. Aún no hay evidencia para afirmar qué segmentos
concretos faltan en OSM.

Para el levantamiento, registra por cada puerta o tramo las coordenadas WGS84,
precisión, fecha, nivel, evidencia, horario y restricciones. Recorre de forma
continua la conexión entre cada acceso exterior candidato y la primera
intersección existente, y desde las puertas del campus hasta las calles
exteriores. Comprueba rejas, cruces de calle, rampas, escaleras y conexiones
entre edificios. Conserva los registros por ID KML u OSM en metadatos aparte.
Con evidencia revisada, edita una copia local del extracto en formato OSM,
preserva nodos compartidos solo en cruces transitables y registra los cambios
en un `.osc` compatible y versionado respecto a la fuente. Aplica los cambios
con `osmium apply-changes BASE.osm.pbf CAMBIOS.osc -o REVISADO.osm.pbf`,
valida referencias con `osmium check-refs REVISADO.osm.pbf` y reconstruye en
otra revisión para comparar los informes. La publicación en OSM requiere
autorización. [Aplicación local de cambios con Osmium](https://docs.osmcode.org/osmium/latest/osmium-apply-changes.html).

## Contrato y pruebas del motor

El banco envía `POST /route` con `locations: [{lat, lon, search_cutoff}, ...]`,
`costing: "pedestrian"`, `units: "kilometers"`, `language: "es-ES"`. El corte
de laboratorio es 50 m. En éxito, lee `trip.summary.length` en km y
`trip.summary.time` en segundos, `trip.legs[].maneuvers[].instruction` y la
geometría `trip.legs[].shape` Polyline6. Para Mapbox, se decodifica a
`[longitud, latitud]`. Conserva el estado HTTP y `error_code` al gestionar
fallos. `/locate` informa candidatos de correlación, mientras que los
extremos de la ruta indican dónde empieza y acaba la geometría devuelta.
[Route](https://valhalla.github.io/valhalla/api/route/api-reference/) · [Locate](https://valhalla.github.io/valhalla/api/locate/api-reference/) · [Polyline6](https://valhalla.github.io/valhalla/api/decoding/).

Los casos cubren un control positivo derivado de la red, un GPS simulado en
una vía exterior, DOC-1 acceso 1 como origen de edificio técnico y BIB-01
acceso 1 como destino de ambos modos. Los negativos cubren un punto fuera del
extracto, y cuando existen en los datos, un componente aislado y un tramo
`foot=no` suficientemente alejado de vías candidatas. Se registra el ajuste de
los extremos, la longitud aproximada fuera del perímetro y se intenta auditar
los IDs OSM recorridos con `/trace_attributes`. Una traza incompleta queda
marcada en el resumen. La longitud fuera del campus requiere revisión visual,
especialmente en recorridos entre edificios. Los puntos de nivel 2 quedan
fuera de las solicitudes de prueba. [Trace Attributes](https://valhalla.github.io/valhalla/api/map-matching/api-reference/).

Repite las sondas con el PBF revisado y conserva métricas, respuestas y ruta de
control. Antes de habilitar edificios, contrasta las rutas y verifica en campo
sus accesos exteriores continuos.

## Fase 3B · Cliente móvil

El adaptador HTTP de `RoutingService` envía `POST /route` en modo
`pedestrian` y convierte Polyline6, km, segundos y maniobras al dominio. El
proveedor de Riverpod separa el perfil del motor de la interfaz. La validación
de perfiles accesibles, barreras, pendientes y escaleras queda pendiente.
La aplicación refresca el mapa sin remontar el widget nativo y conserva la
geometría al cambiar de estilo. Cada edición, cancelación o cierre invalida
las respuestas pendientes. El guiado avanza al confirmar cada paso.

Configura `VALHALLA_BASE_URL` con `--dart-define`. Usa la base sin `/route`.
HTTPS admite una URL privada con certificado válido. Para depuración Android,
HTTP se limita al alias local del emulador y a loopback. Por defecto se
requieren accesos confirmados en el catálogo geográfico
(`routing_destination: true` y `exterior_status: verified`).
`VALHALLA_TEST_ACCESS=true`, exclusivo de compilaciones `debug`, permite
usar únicamente DOC-1 acceso 1 y BIB-01 acceso 1. El panel indica que la ruta
es una prueba técnica. La segunda planta de biblioteca queda excluida.

La fase 3B.3 conserva el entero `maneuvers[].type` como `tipo` en
`InstruccionRuta`. La tarjeta muestra un símbolo neutral si el código falta
o no tiene un icono asociado. El texto, el tramo y los segundos siguen
proviniendo de la respuesta del motor. [Tipos de maniobra de Valhalla](https://github.com/valhalla/valhalla/blob/3.6.3/proto/directions.proto#L37-L83).

### Ubuntu con emulador Android

```bash
flutter pub get
flutter analyze
flutter test
python3 tools/kml_a_geojson.py --check
git diff --check
bash tools/routing/run.sh start
curl --fail http://127.0.0.1:8002/status
flutter emulators --launch micro_ai
flutter devices
flutter run --debug -d emulator-5554 \
  --dart-define=VALHALLA_BASE_URL=http://10.0.2.2:8002 \
  --dart-define=VALHALLA_TEST_ACCESS=true
```

Sustituye `emulator-5554` por el ID que muestre Flutter. El alias
`10.0.2.2` conecta con el loopback de Ubuntu. Para probar el origen GPS, usa
la posición exterior de la sonda inicial con
`adb -s emulator-5554 emu geo fix -98.6828264 19.98166465` y toca **Mi
ubicación**. Elige Biblioteca como destino. Para el origen manual, selecciona
Docencia 1 → Biblioteca. Revisa el encuadre, cambia el estilo y confirma los
pasos del guiado. [Red del emulador Android](https://developer.android.com/studio/run/emulator-networking-address).

### Android físico por USB

Con depuración USB habilitada, usa la conexión inversa de ADB. El contenedor
permanece enlazado a `127.0.0.1` en Ubuntu. [Conexión local con ADB reverse](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server).

```bash
adb devices
adb -s ID_ANDROID reverse tcp:8002 tcp:8002
flutter run --debug -d ID_ANDROID \
  --dart-define=VALHALLA_BASE_URL=http://127.0.0.1:8002 \
  --dart-define=VALHALLA_TEST_ACCESS=true
adb -s ID_ANDROID reverse --remove tcp:8002
```

En iOS usa macOS/Xcode y un endpoint HTTPS privado, con el certificado de
confianza en el dispositivo y acceso por red de desarrollo o VPN. La
compilación y la conexión física en iOS siguen pendientes. La fase 3B requiere
validación con Valhalla en vivo y Mapbox nativo. La ejecución offline nativa
queda para otra fase.

## Fase 3B.1 · Espacios, cobertura y ubicación

Ambos extremos pueden ser espacios del catálogo. Se conserva el ID propio de
cada espacio o cubículo, su edificio, nivel, tipo y referencia interior
disponible. El cálculo exterior resuelve un acceso verificado por edificio y
prefiere el nivel exacto si está registrado. Dos espacios del mismo edificio
muestran referencias del catálogo sin solicitar un tramo exterior.
El mapa usa una silueta vectorial local, rasterizada una vez en memoria para
el símbolo de Mapbox. Un polígono geodésico representa la precisión horizontal.
El mapa y el selector comparten el GPS. Con la autorización concedida, un
canal de eventos actualiza el marcador y su precisión durante la sesión
visible y activa. Las muestras que superan 30 s de antigüedad caducan. El
botón «Mi ubicación actual» centra explícitamente. La ruta conserva su
geometría y su punto de partida hasta solicitar otro cálculo.

El cliente exige la envolvente y el SHA-256 del PBF usados por el grafo. El
siguiente comando exporta ambos desde `graph/metrics.json`. Usa el mismo
directorio de datos al iniciar el contenedor y al exportar las métricas.
Tener un punto dentro del rectángulo permite consultar Valhalla. La existencia
de un camino cercano se comprueba con la respuesta del motor. Se conservan
`pedestrian`, km y el JSON `lat`/`lon` de las sondas archivadas. El código 154
indica distancia máxima, 171 falta de caminos cercanos y 442 falta de ruta.
El log de depuración contiene el estado HTTP y el código numérico, sin URL,
coordenadas ni cuerpo de solicitud.

Ejecuta desde Ubuntu, con el contenedor ligado a loopback:

```bash
flutter pub get
flutter analyze
flutter test
python3 tools/kml_a_geojson.py --check
git diff --check
python3 tools/routing/mobile_config.py routing/data/graph/metrics.json > routing/data/valhalla-mobile.json
bash tools/routing/run.sh start
curl --fail http://127.0.0.1:8002/status
flutter emulators --launch micro_ai
flutter devices
adb -s emulator-5554 emu geo fix -98.6862684146 19.9787310524
flutter run --debug -d emulator-5554 --dart-define-from-file=routing/data/valhalla-mobile.json --dart-define=VALHALLA_BASE_URL=http://10.0.2.2:8002 --dart-define=VALHALLA_TEST_ACCESS=true
```

En Android físico, usa el mismo manifiesto local y el puerto inverso por USB:

```bash
adb devices
adb -s ID_ANDROID reverse tcp:8002 tcp:8002
flutter run --debug -d ID_ANDROID --dart-define-from-file=routing/data/valhalla-mobile.json --dart-define=VALHALLA_BASE_URL=http://127.0.0.1:8002 --dart-define=VALHALLA_TEST_ACCESS=true
adb -s ID_ANDROID reverse --remove tcp:8002
```

Para el grafo revisado, vuelve a generar el manifiesto con sus métricas. En
iOS usa el mismo manifiesto y el endpoint privado HTTPS documentado arriba.
Queda pendiente comprobar físicamente los accesos, el tema nativo Android,
las atribuciones, el encuadre GPS y la restauración de capas al cambiar el
estilo en Android e iOS.

## Fase 3C.3 · Motor Android offline experimental

**Cierre funcional en emulador Android 14 x86_64 (API 34, páginas de
4096 bytes).** HTTP sigue siendo el modo predeterminado. Las validaciones
físicas y de distribución siguen pendientes.

`RoutingService` admite Valhalla HTTP y Valhalla Mobile 0.6.6. Ambos usan la
misma solicitud peatonal en español, el mismo parser y los mismos modelos.
El resultado conserva los puntos solicitados, los extremos ajustados, la
envolvente y su hash, la geometría, las maniobras y el motor. La cobertura
HTTP se identifica por el PBF y la offline por el tar. La envolvente no
garantiza conectividad ni valida un acceso.

En Android, el canal `potro_mapa/rutas_offline` inicia un actor en el primer
cálculo. Comparte la inicialización, serializa JNI fuera del hilo de
interfaz y libera el actor al desacoplar el motor Flutter. El ViewModel
sigue descartando resultados obsoletos aunque JNI termine un cálculo ya
iniciado. El build experimental empaqueta
únicamente una copia del grafo provisional 3.9.3, con tres tiles e índice.
La preparación comprueba el hash y Android verifica el archivo privado
antes de abrirlo. Si la copia privada está dañada, Android la restaura
atómicamente desde el APK. El actor usa el tar local y tiene desactivados
los tiles remotos. Se conservan los permisos de red de Mapbox y Supabase.

### Compilar y ejecutar en micro_ai

Desde la raíz del proyecto, con el `config.env` existente, el grafo
validado en `routing/data/graph/` y Java 17. Ejecuta una compilación a la
vez. Usa el identificador que reporte `flutter devices` si difiere de
`emulator-5554`.

```bash
export JAVA_HOME="$HOME/development/jdk17"
export PATH="$JAVA_HOME/bin:$PATH"
export GRADLE_OPTS="-Dorg.gradle.workers.max=2 -Dorg.gradle.jvmargs=-Xmx2g"

flutter pub get
flutter analyze --no-fatal-infos
mkdir -p "$HOME/.cache/potro-flutter-tmp"
TMPDIR="$HOME/.cache/potro-flutter-tmp" flutter test --concurrency=1
python3 tools/kml_a_geojson.py --check
git diff --check

flutter emulators --launch micro_ai
flutter devices
adb -s emulator-5554 shell getprop ro.product.cpu.abilist
adb -s emulator-5554 shell getconf PAGE_SIZE
adb -s emulator-5554 emu geo fix -98.6828264000 19.9816646500

ORG_GRADLE_PROJECT_valhallaOffline=maven flutter run --debug -d emulator-5554 \
  --dart-define=VALHALLA_ENGINE=offline --dart-define=VALHALLA_TEST_ACCESS=true
```

La resolución preferida usa Maven Central con versiones fijas. Si la
descarga del wrapper falla, reutiliza el AAR verificado del PoC mediante
este comando. Gradle valida su SHA-256. Los módulos transitivos se
resuelven con los repositorios habituales o con sus cachés locales.

```bash
ORG_GRADLE_PROJECT_valhallaOffline=local flutter run --debug -d emulator-5554 \
  --dart-define=VALHALLA_ENGINE=offline --dart-define=VALHALLA_TEST_ACCESS=true
```

`VALHALLA_ENGINE=http` o la ausencia de esa opción mantienen HTTP. Sin
`ORG_GRADLE_PROJECT_valhallaOffline`, el APK excluye el wrapper y el tar.
Solicitar `offline` en ese APK produce un error tipado. En iOS se comunica
que la plataforma no está disponible para offline sin invocar Android.
El mínimo de iOS permanece en 15.0. La integración para macOS/Xcode y la
evaluación del mínimo 16.4 del paquete Swift quedan pendientes. El modo
offline no cambia automáticamente a HTTP ante fallos.

Para generar los APK debug de validación, ejecuta los builds en serie y
conserva cada salida con un nombre distinto antes del siguiente build.
Los candidatos de acceso requieren debug y la bandera explícita. Quita
la bandera para la comprobación de restricciones.

```bash
apk_dir=$(mktemp -d tools/routing/poc_mobile/.local/build-3c3.XXXXXX)
ORG_GRADLE_PROJECT_valhallaOffline=local flutter build apk --debug \
  --dart-define=VALHALLA_ENGINE=offline --dart-define=VALHALLA_TEST_ACCESS=true
cp build/app/outputs/flutter-apk/app-debug.apk "$apk_dir/potro-mapa-offline-debug.apk"
python3 tools/routing/mobile_config.py routing/data/graph/metrics.json > routing/data/valhalla-mobile.json
ORG_GRADLE_PROJECT_valhallaOffline=off flutter build apk --debug \
  --dart-define=VALHALLA_ENGINE=http --dart-define=VALHALLA_TEST_ACCESS=true \
  --dart-define-from-file=routing/data/valhalla-mobile.json \
  --dart-define=VALHALLA_BASE_URL=http://10.0.2.2:8002
cp build/app/outputs/flutter-apk/app-debug.apk "$apk_dir/potro-mapa-http-debug.apk"
```

**Gradle.** El desarrollador compiló con AGP 9.3.1 tras cambiar el
registro a `sourceSets["main"].assets.srcDir(offlineAssets.get().asFile)`.
Así AGP recibe un `File`. La relación productor-consumidor queda
declarada por separado. Las tareas `merge*Assets` dependen de
`prepareRoutingAssets`, que declara los insumos y el directorio de
salida. El directorio es común a las variantes y el enlace depende de
los nombres de tareas. Queda evaluar la Variant API para registrar los
assets generados por variante con su productor asociado.

### Evidencia y criterios de cierre

Los dos APK se inspeccionaron directamente en
`tools/routing/poc_mobile/.local/`. Ambos conservan `INTERNET`, superaron
`zipalign -c -P 16 4` y carecen de entradas ZIP duplicadas.

| APK debug | Tamaño (bytes) | SHA-256 |
| --- | ---: | --- |
| `potro-mapa-offline-x86_64-debug.apk` | 187123569 | `fc09a388a159537eaace145a0bd89d6fd47ff5d48f224154a4a4384e5738987e` |
| `potro-mapa-http-x86_64-debug.apk` | 187122835 | `24750ba6615b4a0fbc78749227764089116d3d3f9065689e58164e52b6e1f6d5` |

El APK offline contiene el wrapper para `arm64-v8a` y `x86_64` y un tar
idéntico al original, con tres tiles e índice, 30 720 bytes y SHA-256
`3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358`.
El APK HTTP excluye el wrapper y `assets/routing_offline/`. La
diferencia de 734 bytes entre APK debug queda abierta para análisis de
empaquetado por ABI. El total de los APK no permite cuantificar por sí
solo el impacto del motor sobre una distribución por ABI.

| Comprobación | Tipo de evidencia | Resultado |
| --- | --- | --- |
| Contrato de ambos motores, tres fixtures, inicialización, errores, cobertura, iOS y ausencia de fallback | Pruebas automatizadas locales | 89/89 en la suite comunicada por el desarrollador. Los tests del canal simulan el puente nativo. |
| Destino obsoleto y accesos sin verificar | Pruebas automatizadas locales y auditoría de código | El ViewModel descarta respuestas obsoletas. Las pruebas excluyen los diez accesos por defecto y limitan la excepción a dos candidatos con la bandera de laboratorio. Pendiente la comprobación funcional sin bandera. |
| Compilación, instalación y separación HTTP/offline | Confirmación del desarrollador e inspección directa de APK | Ambos instalados en API 34. Hashes, ABIs, assets, permisos y alineación ZIP verificados. |
| Cálculo offline con Docker detenido | Registros Android comunicados por el desarrollador y confirmación funcional | Modo avión, Wi-Fi apagado y sin red predeterminada. Carga de tres tiles y ejecución de `algorithm::bidirectional_a*`. |
| DOC-1 y GPS simulado hacia Biblioteca | Confirmación visual del desarrollador | 414 m / ~292 s / 10 maniobras y 308 m / ~217 s / 4 maniobras. Geometría, instrucciones, guiado manual, hoja, minimización, cambio de destino, rechazo fuera de cobertura y recuperación. Sin cierres inesperados observados. La tercera sonda de 1 609 m corresponde al PoC y los fixtures. |
| Regresión de HTTP | Confirmación visual del desarrollador | 9/9. Inicio, mapa y catálogo, las dos rutas de referencia, geometría, instrucciones, guiado, hoja y cambio de destino. |
| Servidor HTTP detenido con el emulador conectado | Confirmación visual del desarrollador | 6/6. La app siguió abierta con mapa y catálogo operativos. Mostró «No hay conexión con el motor de rutas.». Permitió cancelar o cambiar el destino sin generar una ruta ni activar offline. |
| Recuperación de HTTP | Confirmación visual y extracto de registros del servidor aportados por el desarrollador | 4/4. Recuperó el cálculo sin reiniciar la app. Ruta de 605 m y ~8 min hacia Docencia 1. `GET /status` y `POST /route` devolvieron 200. El intervalo del POST fue ~36 ms en el servidor. |
| Dispositivos físicos, estabilidad y empaquetado | Pendiente | ARM64 físico, ejecución real en Android de 16 KB, rendimiento y memoria controlados, estabilidad prolongada, posibles fugas, tamaño por ABI y tamaño instalado. |
| Cobertura y cartografía | Pendiente | Caso reproducible `no_route` con el grafo real, incompatibilidad binaria real y corrección del ajuste de 20,99 m hacia Biblioteca. El negativo de incompatibilidad del PoC comprueba los metadatos. |
| Funciones posteriores | No aplicable al cierre 3C.3 | Integración nativa iOS, gestión versionada del grafo, actualización atómica y rollback (3C.4), y arranque con mapa y catálogo persistidos sin red. |

Las capturas de las pruebas HTTP se comunicaron en conversación. Los
registros y capturas de la app principal no se encontraron en
`.local/`. Los informes existentes de rutas y comparaciones en ese
directorio pertenecen al PoC.

**Memoria de la app principal.** Lecturas debug aportadas por el
desarrollador en sesiones distintas del emulador x86_64.

| Métrica (KiB) | HTTP | Offline |
| --- | ---: | ---: |
| PSS total | 379519 | 415643 |
| RSS total | 379632 | 431020 |
| Native Heap PSS | 82696 | 117617 |
| Swap PSS | 97822 | 91993 |

El PSS difirió en 36 124 KiB (~35,28 MiB, 9,52 % respecto a HTTP).
Las condiciones de las sesiones impiden atribuir toda esa diferencia a
Valhalla. Las cifras de inicialización, latencia y APK ARM64 profile del
[PoC](docs/arquitectura/NAVEGACION_OFFLINE.md#10-resultados-consolidados-de-3c2)
corresponden al prototipo independiente.

## Fase 3C.4 · Actualización y rollback del grafo

La app principal conserva su interfaz. La versión, origen, progreso,
errores y recuperación se consultan con `grafoOfflineViewModelProvider`.
Para gestionar el grafo usa su notificador, que aplica el bloqueo de
guiado. El repositorio Kotlin verifica los paquetes y usa la cola serial
del actor para activarlos. El contrato del manifest y los detalles
de persistencia están en [NAVEGACION_OFFLINE.md](docs/arquitectura/NAVEGACION_OFFLINE.md#12-repositorio-android-de-grafos--3c4).

La distribución de laboratorio exige APK debug, clave pública local
y URL explícita. El cliente admite HTTP o HTTPS únicamente en
`127.0.0.1` y `10.0.2.2` con puerto explícito. No sigue redirecciones,
no usa proxy y rechaza respuestas distintas de 200, rangos y
codificación distinta de identity. La distribución de producción sigue
deshabilitada. Cualquier proveedor futuro deberá usar HTTPS y fijar
las claves y destinos autorizados.

### Laboratorio local

Desde la raíz de Potro Mapa, con el tar original disponible. Crea una clave
para este ensayo y conserva el directorio mientras validas persistencia.
Si ya tienes la clave pública de un laboratorio previo, no la sobrescribas
sin conservar primero su par. El servidor solo publica `publish/`.

```bash
set -e
umask 077
lab_dir=$(mktemp -d tools/routing/poc_mobile/.local/graph-lab.XXXXXX)
mkdir -p "$lab_dir/publish" android/app/src/debug/assets
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$lab_dir/lab.pem"
test ! -e android/app/src/debug/assets/valhalla_lab_key.der
openssl pkey -in "$lab_dir/lab.pem" -pubout -outform DER   -out android/app/src/debug/assets/valhalla_lab_key.der
python3 tools/routing/poc_mobile/prepare.py --android-assets "$lab_dir/seed"
python3 tools/routing/graph_package.py "$lab_dir/seed/routing_offline"   "$lab_dir/publish/v2" --version 2 --lab-private-key "$lab_dir/lab.pem"
python3 -m http.server 8090 --bind 127.0.0.1 --directory "$lab_dir/publish"
```

En otra terminal, ejecuta el punto de entrada de laboratorio. Usa
`maven` si no tienes el AAR local. El escenario solicita una ruta con v1 mientras la preparación está
pendiente y vuelve a calcular tras activar v2. Las dos
versiones llevan los mismos tiles y la sonda de 1609 m. Este escenario
prueba el mecanismo de actualización con una sola cartografía.

```bash
ORG_GRADLE_PROJECT_valhallaOffline=local flutter run --debug   -d emulator-5554 -t tools/routing/graph_lab.dart   --dart-define=VALHALLA_ENGINE=offline   --dart-define=GRAPH_LAB_ACTION=activate   --dart-define=GRAPH_LAB_URL=http://10.0.2.2:8090/v2/
```

Antes de activar, puedes ejecutar con `GRAPH_LAB_ACTION=prepare`.
Fuerza el cierre del proceso en el emulador de pruebas y vuelve a abrir
con `GRAPH_LAB_ACTION=status`. La versión activa se conserva y el
candidato abandonado se descarta. Después repite con `activate`.

Espera `GRAFO LAB OK activate activa=2 anterior=1`. Detén el servidor.
Vuelve a ejecutar con `GRAPH_LAB_ACTION=status` para comprobar
persistencia fuera de red. Repite con `GRAPH_LAB_ACTION=rollback` para
volver a v1. Con servidor restablecido el mismo paquete v2 debe recibir
`versionRepetida` tras rollback. Para otro candidato, prepara un
directorio nuevo con una versión superior. Comprueba también la app
principal con el punto de entrada habitual y el servidor Valhalla
detenido, usando las rutas de 414 m y 308 m autorizadas para laboratorio.
Conserva la clave pública mientras debas validar versiones firmadas.

### Comprobaciones

```bash
flutter analyze --no-fatal-infos
mkdir -p "$HOME/.cache/potro-flutter-tmp"
TMPDIR="$HOME/.cache/potro-flutter-tmp" flutter test --concurrency=1
(cd android && ORG_GRADLE_PROJECT_valhallaOffline=local   ./gradlew --max-workers=1 -Dorg.gradle.jvmargs=-Xmx1g :app:testDebugUnitTest)
(cd tools/routing/poc_mobile && python3 -m unittest discover -s tests)
python3 tools/kml_a_geojson.py --check
git diff --check
```

| Criterio | Evidencia de esta intervención |
| --- | --- |
| Manifest, firma, integridad, replay y rollback | JVM con firma ECDSA real, fuente falsa y archivos temporales. El paquete firmado del tar real pasó OpenSSL y comparación byte a byte. |
| Instalación, migración, recuperación, candidatos y persistencia | JVM con almacenamiento temporal y fallos inyectados. Los actores y el contenido del tar en esos tests son simulados. |
| Concurrencia, errores, alcance de cobertura y guiado | Pruebas JVM de sesión y Flutter con canal simulado. Compilación Kotlin aislada contra el AAR real y el SDK Android. |
| HTTP predeterminado e independiente | Pruebas Flutter existentes y de selección, ejecutadas de forma aislada. |
| APK, servidor del laboratorio y Valhalla JNI en Android | Validación del desarrollador en API 34 x86_64. Véase la matriz de cierre. |

La preparación de assets conserva `offlineAssets.get().asFile` y el
enlace explícito de tareas. La evaluación de Variant API sigue
pendiente. Se mantienen además las limitaciones de ARM64 físico,
páginas reales de 16 KB, estabilidad, rendimiento y memoria
controlados, tamaño instalado y por ABI, cartografía de Biblioteca,
accesos sin bandera, `no_route`, incompatibilidad binaria real e iOS.

### Cierre de laboratorio Android

**Resultado comunicado en Android API 34 x86_64: 14/15 pruebas
aprobadas completamente (93,33 %) y 1/15 aprobada parcialmente (T14).**
El cierre técnico se limita a este laboratorio. No se volvió a instalar
un APK, ejecutar JNI en el emulador ni probar accesos de producción
durante la auditoría.

| ID | Resultado comunicado | Evidencia contrastada |
| --- | --- | --- |
| T01 | Instalación de v1 desde el APK | Respaldo v1 con `active=1, previous=0, highest=1` y tar original. |
| T02 | Sonda offline de 1609 m en v1 | Registro comunicado `GRAFO LAB ruta v1 1609.0 m`. |
| T03 | Descarga y preparación de v2 | Estado comunicado `activa=1, candidata=2`. Manifest y firma descargados idénticos a los publicados. |
| T04 | Aprobada. Ruta mientras la preparación estaba pendiente. | El criterio cubría la preparación. El solapamiento con la transferencia de bytes quedó sin medir. |
| T05 | Descarte tras reinicio | El candidato persistió tras `adb install -r` y desapareció al iniciar el proceso. El estado consultado mostró `candidata=null`. |
| T06 | Activación JNI de v2 | Registro comunicado `activa=2, anterior=1`. El respaldo posterior también conserva ese estado en `state.backup`. |
| T07 | Sonda JNI de 1609 m en v2 | Registro comunicado `GRAFO LAB ruta v2 1609.0 m`. |
| T08 | Persistencia de v2 en arranque offline | Estado comunicado `activa=2, anterior=1` tras reinicio. Modo avión, Wi-Fi y datos móviles deshabilitados, sin red predeterminada. |
| T09 | Rollback local a v1 | Respaldo con `active=1, previous=2, highest=2, locked=false`. Staging vacío. |
| T10 | Replay de v2 rechazado con `versionRepetida` | El servidor registró GET del manifest y la firma sin GET del tar. El desarrollador reportó estado idéntico después del intento. |
| T11 | Firma inválida rechazada | El desarrollador confirmó el rechazo. OpenSSL rechazó el fixture. Sin registro Android del error específico en los archivos revisados. |
| T12 | Artefacto corrupto rechazado | El desarrollador confirmó el rechazo. La firma del manifest permaneció válida y el SHA-256 del tar difirió. Sin registro Android del error específico en los archivos revisados. |
| T13 | Indisponibilidad del distribuidor manejada | Confirmada por el desarrollador. Sin registro ni código de error específico en los archivos revisados. |
| T14 | **Aprobada parcialmente.** Integración offline de la app principal. | Se observaron rutas de 308 m y 414 m. En el arranque offline, el catálogo no estuvo disponible y el mapa dependió de recursos cargados previamente. El desarrollador restableció temporalmente la conexión para recuperar el catálogo y después confirmó un cálculo nuevo por JNI sin red ni servidor HTTP. |
| T15 | Regresión, indisponibilidad y recuperación HTTP | El desarrollador registró POST `/route` 200 y recuperación sin reinicio, PID 13331. Volvió a Biblioteca con 308 m. Al detener el servidor se mostró «No hay conexión con el motor de rutas.» y siguieron disponibles el mapa y la selección. |

Los registros funcionales de la tabla proceden del desarrollador. La
verificación directa inspeccionó el directorio ignorado
`tools/routing/poc_mobile/.local/graph-lab.G9aRa0`. OpenSSL devolvió
`Verified OK` para el manifest y la firma descargados. Los dos grafos
conservados tienen tres tiles y el mismo tar, SHA-256
`3f64df79e79facf89e0ee6dffd870bcb850d8f2cbf8bf31e651939dce4881358`.
Es una prueba del mecanismo de actualización con geometría fija.
El SHA-256 de `repository-post-rollback-backup.tar` es
`e9daf129cc789c97de554928fadfbec9b9aea92a6aa8838d54053238c1a904b4`.
Se contrastaron su estado, ambos grafos y el manifest y firma de v2
sin restaurar el respaldo.

El APK HTTP inspeccionado de 156 082 839 bytes carece de
`libvalhalla-wrapper.so` y `assets/routing_offline/`, pero contiene la
clave pública debug. El APK HTTP archivado de 3C.3 tampoco contiene
el wrapper o el grafo y carece de la clave. Los APK x86_64 debug
por ABI del laboratorio variaron entre aproximadamente 117 y 149
MiB. Existe además un APK multiarquitectura de 186 323 148 bytes.
Los tamaños individuales no explican la causa de la variación ni
el espacio instalado. La retención del repositorio con `adb install -r`
fue comunicada por el desarrollador.

El contenedor de `run.sh start` usa `--rm` y se elimina al detenerlo.
`docker start` ya no encuentra ese contenedor. Para restablecerlo y
esperar a que responda, ejecuta desde la raíz:

```bash
bash tools/routing/run.sh start
curl --fail --retry 10 --retry-all-errors --retry-delay 1 http://127.0.0.1:8002/status
```

El desarrollador observó `curl 56` durante el arranque y se recuperó
mediante reintentos. La app conserva la independencia de los motores.
El cálculo de rutas funciona offline con el grafo local. La aplicación
aún requiere conexión para cargar inicialmente el catálogo. La
cartografía offline depende de los recursos de Mapbox que se hayan
cargado antes. La autonomía offline completa sigue pendiente.

**Auditoría automatizada.** Se repitieron 95 pruebas Flutter mediante
ejecutor aislado, 14 pruebas Kotlin/JVM, 7 pruebas Python de routing
y 6 del PoC. El análisis Dart dio 27 informativas, sin errores ni
advertencias. KML/GeoJSON y Git pasaron. La CLI de Flutter quedó
bloqueada por las escrituras a `engine.stamp.tmp` y `engine.realm`
en el SDK de solo lectura. Gradle quedó bloqueado al crear
`FileLockContentionHandler` por falta de IP wildcard. Los comandos
Flutter y Gradle de [comprobaciones](#comprobaciones) permiten repetir
esas invocaciones localmente.

**Pendientes.** Android ARM64 físico, páginas de 16 KB en ejecución,
iOS, estabilidad prolongada, métricas controladas, empaquetado por ABI
y tamaño instalado, restauración de respaldos, resistencia a cortes
de energía, incompatibilidad binaria real, `no_route`, validación de
accesos sin bandera y ajuste cartográfico de Biblioteca. Catálogo,
cartografía offline y distribución de producción siguen fuera del
cierre de laboratorio. La migración a Variant API y otras APIs antiguas
de Gradle/Android queda como deuda.

### Custodia y retirada de la clave de laboratorio

Se archivó una copia de la clave pública de 91 bytes en
`tools/routing/poc_mobile/.local/graph-lab.G9aRa0/archived/valhalla_lab_key.der`.
El original y la copia coinciden con la clave pública del ensayo. Ambos
tienen SHA-256
`4054d43394b5487482aa484c535adf1885863fdf0f312c0f61f63c2ee625bb27`.
ADB quedó bloqueado por el sandbox al abrir el listener
`smartsocket`, por lo que se conserva el original en `src/debug/assets`.
El respaldo histórico no sustituye la lectura del estado del emulador.

Con `micro_ai` encendido y el APK debug instalado, ejecuta desde la raíz.
Usa el serial de `adb devices -l` si difiere de `emulator-5554`.
El bloque aborta si ADB falla, el estado cambia o los hashes difieren.
El único archivo que retira es la copia fuente de la clave pública.

```bash
(
  set -euo pipefail
  serial=emulator-5554
  test "$(adb -s "$serial" emu avd name | tr -d '\r' | sed -n '1p')" = micro_ai
  lab_dir=tools/routing/poc_mobile/.local/graph-lab.G9aRa0
  key=android/app/src/debug/assets/valhalla_lab_key.der
  archive="$lab_dir/archived/valhalla_lab_key.der"
  digest=4054d43394b5487482aa484c535adf1885863fdf0f312c0f61f63c2ee625bb27

  adb -s "$serial" exec-out run-as com.example.potro_mapa \
    cat no_backup/routing_offline/state.json |
    python3 -c 'import json, sys
state = json.load(sys.stdin)
expected = {"schema": 1, "active": 1, "previous": 2, "highest": 2, "locked": False}
if state != expected or state["locked"] is not False:
    raise SystemExit(f"Retirada cancelada. Estado inesperado: {state}")
print(json.dumps(state))'

  test -f "$key" && test ! -L "$key" || exit 1
  test -f "$archive" && test ! -L "$archive" || exit 1
  printf '%s  %s\n' "$digest" "$key" "$digest" "$archive" | sha256sum --check
  cmp -- "$key" "$archive"
  rm -- "$key"
)
```

Para reponer temporalmente la clave sin sobrescribir otra, verifica la
copia archivada y restaura el mismo DER. Después usa el punto de entrada
de [laboratorio local](#laboratorio-local) con el servidor apuntando al
`publish/` existente. Con `highest=2`, el paquete v2 sigue sirviendo para
la prueba de replay. Una nueva activación requiere una versión firmada
superior en un directorio nuevo.

```bash
(
  set -euo pipefail
  lab_dir=tools/routing/poc_mobile/.local/graph-lab.G9aRa0
  archive="$lab_dir/archived/valhalla_lab_key.der"
  key=android/app/src/debug/assets/valhalla_lab_key.der
  digest=4054d43394b5487482aa484c535adf1885863fdf0f312c0f61f63c2ee625bb27
  printf '%s  %s\n' "$digest" "$archive" | sha256sum --check
  test ! -e "$key" && test ! -L "$key" || exit 1
  mkdir -p "$(dirname "$key")"
  ( set -o noclobber; cat -- "$archive" > "$key" )
  printf '%s  %s\n' "$digest" "$key" | sha256sum --check
)
```

Según el código, una compilación offline sin esa clave deshabilita la
distribución. Con v1 activa y v2 anterior, el arranque conserva ambas
referencias y el máximo de versión. El indicador puede ofrecer rollback
porque la referencia anterior existe. El intento de abrir v2 devuelve
`claveDesconocida` antes de cambiar el actor o el estado. Si se instala
esa compilación con v2 activa, el arranque puede recuperar v1 y limpiar
v2 si queda sin referencias. El comportamiento se dedujo del código y
queda sin prueba en el emulador. Los APK ya compilados conservan los
assets que tenían al generarse.

## Fase 3C.5 · Integración funcional

El panel «Cómo llegar» presenta la preparación del motor local en el
primer cálculo, indica su disponibilidad y muestra los errores tipados.
«Volver a calcular» conserva las selecciones, incluso tras un fallo al
abrir el grafo. Un error de cobertura mantiene el motor disponible.
«No hay conexión con el motor de rutas» pertenece al modo HTTP.

Antes de esperar el GPS, el ViewModel reserva la solicitud. Las nuevas
selecciones y la cancelación invalidan su resultado. No se inicia otro
cálculo mientras hay una solicitud vigente, un cambio de grafo o guiado.
El cambio de grafo por el ViewModel invalida la vista previa y se
bloquea durante el guiado. La verificación de cobertura sigue usando
el grafo devuelto por la misma operación JNI. No hay cambios en Kotlin,
Gradle, los proveedores, la distribución ni los accesos.

### Validación local

```bash
mkdir -p "$HOME/.cache/potro-flutter-tmp"
flutter pub get
flutter analyze --no-fatal-infos
TMPDIR="$HOME/.cache/potro-flutter-tmp" flutter test --concurrency=1
python3 tools/kml_a_geojson.py --check
git diff --check
```

En el entorno de esta intervención, `dart analyze` registró los 27
avisos informativos conocidos, sin errores ni advertencias. Las 100
pruebas Dart/Flutter pasaron con `flutter_tester` aislado, binding
automatizado y hit testing estricto. Flutter CLI no pudo escribir
`engine.stamp.tmp.*` y `engine.realm` en la caché de solo lectura
del SDK. Las pruebas con canal simulado comprueban el contrato y la
interfaz. El desarrollador ejecutó después la compilación y validación
nativa del APK corregido.

### Validación manual en Android

Con el grafo original y el AAR local ya disponibles, ejecuta desde la raíz.
La bandera de accesos de prueba se usa solo para repetir las rutas
técnicas del emulador debug.

```bash
flutter emulators --launch micro_ai
flutter devices
adb -s emulator-5554 emu geo fix -98.6828264000 19.9816646500
(
  set -eu
  test ! -e android/app/src/debug/assets/valhalla_lab_key.der
  ORG_GRADLE_PROJECT_valhallaOffline=local flutter run --debug -d emulator-5554 \
    --dart-define=VALHALLA_ENGINE=offline --dart-define=VALHALLA_TEST_ACCESS=true
)
```

Carga el mapa y el catálogo conectado. Selecciona el origen y el
destino de una ruta de referencia antes de calcular. Detén Valhalla HTTP
si está en ejecución y aísla el emulador desde otra terminal.

```bash
bash tools/routing/run.sh stop
adb -s emulator-5554 shell cmd connectivity airplane-mode enable
adb -s emulator-5554 shell svc wifi disable
adb -s emulator-5554 shell dumpsys connectivity | rg 'Active default network'
```

Comprueba el cálculo con la red predeterminada ausente. Usa DOC-1 a
Biblioteca (414 m) o el GPS simulado a Biblioteca (308 m). Confirma
geometría, instrucciones y retorno desde segundo plano. Prueba pulsar
dos veces, cambiar de destino o cancelar mientras se prepara el motor,
y reintentar sin perder las selecciones tras una ubicación fuera de
cobertura.

Para la regresión HTTP, sal de la sesión `flutter run` y vuelve a
conectar el emulador. Inicia el servidor y ejecuta el APK sin el wrapper.

```bash
adb -s emulator-5554 shell cmd connectivity airplane-mode disable
adb -s emulator-5554 shell svc wifi enable
bash tools/routing/run.sh start
python3 tools/routing/mobile_config.py routing/data/graph/metrics.json > routing/data/valhalla-mobile.json
ORG_GRADLE_PROJECT_valhallaOffline=off flutter run --debug -d emulator-5554 \
  --dart-define=VALHALLA_ENGINE=http --dart-define=VALHALLA_TEST_ACCESS=true \
  --dart-define-from-file=routing/data/valhalla-mobile.json \
  --dart-define=VALHALLA_BASE_URL=http://10.0.2.2:8002
```

Calcula con el servidor activo. Detén el servidor para comprobar el
error de conexión y vuelve a iniciarlo. Reintenta la misma selección
sin reiniciar la aplicación. Repite sin `VALHALLA_TEST_ACCESS` para
confirmar que se mantienen las restricciones de accesos.

iOS puede usar el motor HTTP con `VALHALLA_BASE_URL` HTTPS y los
`VALHALLA_GRAPH_*` del grafo servido. El mínimo sigue en iOS 15 y la
validación queda pendiente en macOS/Xcode. El catálogo y los mapas
offline corresponden a fases posteriores.

### BUG-3C5-001 · Validación de cámara

El commit base `fb8fd13b7231db4521f6b0678b4c6246f1aa5f4a` ya llamaba a
`_mover()` desde `didUpdateWidget` para centrar GPS o un edificio.
Con zoom explícito, la rama que espera al controlador no se ejecutaba y
la lectura de `context.size` ocurría durante build. El encuadre de ruta
ya difería la primera lectura. Los movimientos de GPS, edificio, campus,
zoom y encuadre pasan ahora por un callback por frame. Se usan las
dimensiones del layout vigente y la orden más reciente. La comprobación
tras esperar a Mapbox evita aplicar respuestas de una geometría anterior
o tras desmontar el widget.

En Ubuntu, ejecuta el caso dirigido y continúa con el
[arranque offline de 3C.5](#validación-manual-en-android). Desde otra
terminal, observa los registros del proceso actual sin limpiar logcat.

```bash
mkdir -p "$HOME/.cache/potro-flutter-tmp"
TMPDIR="$HOME/.cache/potro-flutter-tmp" flutter test --concurrency=1 test/features/mapa/presentation/mapa_mapbox_camara_test.dart
pid=$(adb -s emulator-5554 shell pidof -s com.example.potro_mapa | tr -d '\r')
test -n "$pid" && adb -s emulator-5554 logcat --pid="$pid" -v threadtime -T 1
```

Pulsa «Mi ubicación actual», cambia entre edificios y calcula dos rutas
con extremos diferentes. Prueba los controles de zoom y «Centrar campus».
Comprueba el centro y el espacio que reserva el panel. Minimiza el panel,
usa «Encuadrar recorrido» y sal del mapa durante un encuadre. Confirma
que el registro queda libre de `Cannot get size during build` y que se
aplica el último encuadre solicitado. La regresión ya reproduce el error
del commit base con el widget real y un controlador simulado. La
animación y el padding del mapa nativo pasaron la validación del desarrollador
en el emulador de laboratorio.


### Cierre de 3C.5 · Evidencias del 30 de noviembre

**12/12 comprobaciones funcionales y 8/8 de cámara aprobadas** según el desarrollador en Android API 34 x86_64 (`micro_ai`). El cierre cubre el laboratorio.

| ID | Evidencia comunicada por el desarrollador |
| --- | --- |
| F01 | Flutter CLI en Ubuntu: 103/103 en ~7 s, incluidas tres regresiones de cámara. |
| F02 | `flutter analyze --no-fatal-infos`: 0 errores, 0 advertencias, 27 avisos conocidos. KML/GeoJSON y `git diff --check` conformes. |
| F03 | APK offline corregido, debug x86_64, compilado en 11,8 s e instalado conservando datos. |
| F04 | Inicialización local e interfaz disponibles. |
| F05 | Nuevo cálculo offline por JNI con red predeterminada ausente, contenedores apagados y servidor HTTP detenido. |
| F06–F07 | Solicitudes repetidas y cambios de destino pasan en la app y en pruebas automatizadas. La prueba Android no midió solapamiento entre solicitudes. |
| F08–F09 | Con el servidor detenido, «No hay conexión con el motor de rutas.» El reintento falló de forma controlada y conservó Biblioteca (BIB-01) y Docencia 1 (DOC-1). El caso cubre HTTP. La recuperación ante corrupción local sigue pendiente de comprobaciones adicionales. |
| F10 | `schema=1, active=1, previous=2, highest=2, locked=false`. Directorios v1 y v2 conservados, staging vacío. La autenticación de v2 requiere la clave de laboratorio. |
| F11–F12 | Regresión y recuperación HTTP verificadas visualmente y con registros de solicitudes. La sesión conservó PID 8600 y ambas selecciones. Los registros filtrados carecen de códigos HTTP 200 explícitos. |
| C01–C08 | Centrar GPS, seleccionar Biblioteca, alternar edificios rápidamente, encuadrar GPS–Biblioteca y DOC-1–Biblioteca, comprobar padding, salir y volver al mapa, y recalcular offline. La revisión corregida no reprodujo `Cannot get size during build`. |

Offline, PID 7282, ventana 11:35:21–11:36:28 CST. Los registros comunicados de
`bidirectional_a*` fueron 11:35:43.256, 11:36:03.585, 11:36:03.892, 11:36:04.098,
11:36:06.190, 11:36:06.354 y 11:36:06.557. Las siete entradas corresponden al
algoritmo y no permiten contar solicitudes independientes. El desarrollador
no observó excepciones ni cierres fatales.

HTTP 3.9.3, red predeterminada 103. Solicitudes comunicadas en CST:
11:39:45.589104, 11:39:50.167804 y 11:39:57.420209. Servidor indisponible
a las 11:40:46, recuperado a las 11:42:04. Nuevo `POST /route` a las
11:42:09.088981 y fin de prueba a las 11:42:22. La captura del error y las
observaciones visuales fueron comunicadas por el desarrollador.

#### Inspección directa de los APK existentes

| APK debug x86_64 | Bytes | SHA-256 |
| --- | ---: | --- |
| `tools/routing/poc_mobile/.local/graph-lab.G9aRa0/3c5-offline-camera-fixed-x86_64-debug.apk` | 156 088 052 | `22212628c6b27112f9cb141b2fc8e5165e25e76f21c386dc0dd49b3dd3578243` |
| `build/app/outputs/flutter-apk/app-x86_64-debug.apk` | 156 087 801 | `c23cf93410ad868dccdf2e86db4f8dc659873c2882ca6bd12f52e010c18098ba` |

El APK offline tiene el wrapper x86_64 de 7 974 584 bytes y tres entradas
`routing_offline`: configuración, manifest y tar de 30 720 bytes. El hash
del tar coincide con el de referencia. Esas entradas y el wrapper faltan en
el inventario ZIP HTTP. Ambos ZIP carecen de entradas duplicadas y de la
clave pública de laboratorio. Tampoco apareció la secuencia binaria exacta
del DER archivado en los APK. La inspección consultó nombres y datos de
enrutamiento, sin exponer la configuración de credenciales del cliente.

El offline añade 9 369 919 bytes al sumar los tamaños comprimidos de
las entradas ZIP. El HTTP tiene 9 369 668 bytes más fuera de esas
cargas, principalmente huecos entre entradas. Ambos tienen un bloque
de firma de 4 096 bytes. El saldo es de 251 bytes y ambos se muestran
como 149 MiB. Se identificó dónde está la diferencia. El origen de los
huecos en el proceso de empaquetado sigue sin confirmarse. La comparación
debug no mide el incremento de distribución en release.

En esta auditoría se verificaron los artefactos sin compilar ni instalar.
Se ejecutaron KML/GeoJSON (1/14/10/6 entidades) y `git diff --check`.
`flutter pub get` quedó bloqueado por el SDK de solo lectura al escribir
`engine.stamp.tmp.*` y `engine.realm`. Se reutilizó la suite estándar
comunicada para la misma revisión funcional.
[Compatibilidad y pendientes de 3C.6](docs/arquitectura/NAVEGACION_OFFLINE.md#auditoría-consolidada-de-3c6-y-camino-al-mvp).
