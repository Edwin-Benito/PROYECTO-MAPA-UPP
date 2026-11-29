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
