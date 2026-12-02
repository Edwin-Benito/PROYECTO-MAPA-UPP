# Fase 4 · Catálogo y búsqueda sin conexión

## Fuente inicial

El snapshot v1 contiene siete edificios corroborados entre
[`buildings.geojson`](../../assets/geo/buildings.geojson),
[`datos-iniciales.sql`](../datos-iniciales.sql) y
[`navegacion-edificios.sql`](../navegacion-edificios.sql). Incluye siete
plantas documentadas de DOC-1, DOC-2 y BIB-01, y diez tipos del catálogo SQL.
La geometría de edificios proviene del KML institucional convertido a
GeoJSON. Se excluye el registro contenedor `CAMPUS`.

Faltan fichas interiores confirmadas, cubículos, planos y plantas verificadas
de CAF-01, CAF-02, MOD-01 y TIENDA-01. Las tres «Aula … - P1» del SQL inicial
usan polígonos de edificios. La ampliación contiene ejemplos con posiciones
de referencia. El snapshot lleva cero espacios, cubículos y planos hasta
contar con un inventario público verificable. Los diez puntos de acceso
GeoJSON siguen separados del inventario y sujetos a la validación existente.

```bash
python3 tools/catalogo/generar_snapshot.py
python3 tools/catalogo/generar_snapshot.py --check
```

## Lectura local y actualización

`CatalogoLocal` implementa los contratos de edificios, búsqueda, espacios y
cubículos. El mapa, la búsqueda global, las fichas y el selector de destinos
leen SQLite por medio de sus providers existentes. Comparten una preparación
en curso y usan el snapshot empaquetado al faltar un catálogo persistente.
El arranque de Flutter depende de la configuración empaquetada, y las
consultas locales se ejecutan sin inicializar Supabase. El repositorio legado
de navegación conecta a Supabase únicamente cuando lo invocan.

La búsqueda normaliza mayúsculas y acentos, consulta por fragmentos
parametrizados y combina nombre, código, identificador, edificio, tipo y alias
públicos. Las sugerencias permiten un término vacío. Los términos escritos
requieren dos caracteres y el usuario puede combinar hasta tres categorías
según RF-BUS-001/002. Las fichas pueden mostrar orientación interior textual.
El motor exterior sigue resolviendo accesos por código de edificio mediante
el GeoJSON existente. Mapbox puede carecer de mapa base en frío y el catálogo
permanece consultable. La cartografía de RNF-DIS-002 y AC-05 se valida en fase 5.

SQLite pasa de v1 a v2 en `potro_mapa_offline.db`. La migración agrega tablas
`catalogo_*`, claves foráneas, unicidad por código de edificio y número de
piso, e índices de espacios por piso y tipo. Nodos y aristas legados permanecen
en sus tablas. Un APK anterior que espera v1 puede rechazar abrir v2 por
el control de versión de sqflite. Al activar una publicación, las altas, bajas y el registro de
versión y hora UTC de instalación comparten una transacción. Un fallo de
validación o escritura conserva la versión anterior. Reiniciar vuelve a usar
la última versión confirmada. Una versión igual o anterior se ignora. Para
revertir contenido, el publicador debe emitir una nueva versión monotónica.

## Contrato de publicación

El JSON contiene `esquema: 1`, `version` entera positiva creciente,
`completo: true`, `conteos` exactos y seis listas obligatorias. Cada fila
incluye `id`. El publicador genera las seis listas desde una única versión
confirmada del inventario público.

| Lista | Campos principales |
|---|---|
| `edificios` | `codigo`, `nombre`, y opcionales `coordenadas: {lat, lng}`, `tipo_edificio`, `alias` |
| `pisos` | `edificio_id`, `numero`, `nombre` |
| `tipos` | `nombre`, `categoria`, e `icono` opcional |
| `espacios` | `piso_id`, `tipo_id`, `nombre`, `estado`, y opcionales `codigo`, `alias`, `descripcion`, `capacidad`, `accesos` textual |
| `cubiculos` | `espacio_id`, `numero_cubiculo` |
| `planos` | `piso_id`, `version`, `url` HTTPS pública, `formato`, y `publicado_en` opcional. Solo metadatos. |

La primera publicación remota debe superar v1 y conservar los IDs ya
publicados. El snapshot usa `edificio:<codigo>` y `piso:<codigo>:<numero>`
para los registros de la semilla. El inventario futuro debe traducir sus UUID
de origen a esos IDs donde ya existan y conservar los identificadores de
espacios en todas las publicaciones posteriores. Las bajas se omiten de la
publicación. El cliente valida formato, rangos, duplicados, relaciones,
versiones y conteos. Las filas solo admiten los campos públicos de la tabla.
El publicador debe excluir información personal de los textos libres y
descartar campos administrativos antes de publicar.

La fuente remota opcional lee una URL pública HTTPS autorizada mediante
`--dart-define=CATALOGO_SNAPSHOT_URL=<URL_PUBLICA_HTTPS>`. Exige HTTP 200 sin
rango parcial ni redirecciones, limita la descarga a 4 MiB y tiene un máximo
de 15 segundos. Los conteos detectan truncamientos y omisiones respecto al
documento publicado. La consistencia del inventario depende de que el
publicador produzca una revisión completa y atómica. La app inicia la
consulta tras presentar la interfaz y al reanudarla, con cinco minutos entre
intentos automáticos. Deslizar para actualizar permite reintentar. Una
petición en curso se comparte y los resultados locales siguen visibles.

Las tablas y RPC actuales de Supabase carecen de una publicación completa
con versión y conteos comunes. La URL queda vacía por defecto. El panel
administrativo podrá publicar respetando el contrato en un entorno autorizado.
Las políticas de `rol_app` siguen pendientes de revisión antes de habilitar
escrituras administrativas. La fase 4 mantiene los servicios de producción
intactos.

## Validación en Ubuntu y Android

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test --concurrency=1
python3 tools/catalogo/generar_snapshot.py --check
python3 tools/kml_a_geojson.py --check
git diff --check

flutter emulators --launch potro_mapa
adb devices -l
```

Para probar sobre la instalación existente, conserva una copia del APK
anterior si su ruta coincide con la salida del build. Reemplaza el APK
solo con autorización y verifica que el repositorio de grafos permanezca
intacto. Ejecuta desde la raíz y ajusta el ID del emulador según `adb devices`.

```bash
serial=emulator-5554
app=com.example.potro_mapa
usuario=$(adb -s "$serial" shell am get-current-user | tr -d '\r')
apk=build/app/outputs/flutter-apk/app-x86_64-debug.apk
grafo=no_backup/routing_offline/state.json
estado_antes=$(adb -s "$serial" shell run-as "$app" --user "$usuario" cat "$grafo") || exit 1

if [ -f "$apk" ]; then
  resguardo=$(mktemp -d tools/routing/poc_mobile/.local/catalogo4.XXXXXX)
  cp -a -- "$apk" "$resguardo/apk-anterior.apk"
fi
if [ ! -f routing/data/valhalla-mobile.json ]; then
  python3 tools/routing/mobile_config.py routing/data/graph/metrics.json \
    > routing/data/valhalla-mobile.json
fi
export TMPDIR="$HOME/.cache/potro-flutter-tmp"
mkdir -p "$TMPDIR"
ORG_GRADLE_PROJECT_valhallaOffline=local \
env 'ORG_GRADLE_PROJECT_force-version-code-ignoring-abi=true' \
flutter build apk --debug \
  --split-per-abi --target-platform android-x64 \
  --dart-define=VALHALLA_ENGINE=offline \
  --dart-define=VALHALLA_TEST_ACCESS=false \
  --dart-define-from-file=routing/data/valhalla-mobile.json
adb -s "$serial" install -r "$apk"
estado_despues=$(adb -s "$serial" shell run-as "$app" --user "$usuario" cat "$grafo") || exit 1
test "$estado_antes" = "$estado_despues"
```

Para un primer arranque aislado, usa un usuario Android secundario nuevo si
la imagen lo permite. El paquete instalado se comparte y cada usuario tiene
sus propios datos. Si la imagen solo admite un usuario o queda poco espacio,
usa un AVD de prueba separado cuando haya espacio disponible.
[Pruebas multiusuario en AOSP](https://source.android.com/docs/devices/admin/multi-user-testing).

```bash
anterior=$(adb -s "$serial" shell am get-current-user | tr -d '\r')
adb -s "$serial" shell pm list users
adb -s "$serial" shell pm get-max-users
creado=$(adb -s "$serial" shell pm create-user 'Potro CAT-02' | tr -d '\r')
uid=$(printf '%s\n' "$creado" | sed -n 's/^Success: created user id \([1-9][0-9]*\)$/\1/p')
[[ -n "$uid" && "$uid" != "$anterior" ]] || exit 1
adb -s "$serial" shell cmd package install-existing --user "$uid" "$app"
adb -s "$serial" shell am switch-user "$uid"

adb -s "$serial" shell cmd connectivity airplane-mode enable
adb -s "$serial" shell svc wifi disable
adb -s "$serial" shell svc data disable
adb -s "$serial" shell dumpsys connectivity | rg 'Active default network'
adb -s "$serial" shell am start --user "$uid" -n "$app/.MainActivity"
```

Con la red predeterminada ausente, abre **Buscar**, prueba «biblioteca»,
«doc-1» y «cafeteria», y abre las plantas de Biblioteca o DOC-2. Comprueba que
el catálogo funciona incluso cuando falta el mapa base. Selecciona un
destino y comprueba que el cálculo exterior exige un acceso verificado.
Una vez que existan accesos confirmados, valida cálculo por JNI con el
servidor HTTP detenido. Las fichas interiores y la sincronización de extremo
a extremo requieren una publicación autorizada de prueba. Prueba una versión
válida y otra con conteos incorrectos, vuelve a iniciar sin red y verifica que
se conserva la última válida.

```bash
adb -s "$serial" shell am force-stop --user "$uid" "$app"
adb -s "$serial" shell am start --user "$uid" -n "$app/.MainActivity"
# Al terminar, vuelve al usuario original y restaura los ajustes de red usados.
adb -s "$serial" shell am switch-user "$anterior"
```

Ejecuta la integración de sqflite únicamente en un AVD de prueba separado y autorizado. INC-F4-001 registró la desaparición del paquete instalado después de una integración en el emulador actual. Para verificar cambios de interfaz en el emulador actual, usa las pruebas automatizadas del host y la validación manual de un APK autorizado.

```bash
flutter devices
read -r -p "ID del AVD de prueba: " avd_prueba
flutter test -d "$avd_prueba" integration_test/catalogo_sqlite_test.dart
```

## Matriz CAT

| ID | Estado |
|---|---|
| CAT-01 | Verificado. Snapshot v1 reproducible y validado por pruebas. |
| CAT-02 | Primer arranque aislado sin red comunicado en Android API 34 x86_64. Mapa base sin conexión en fase 5. |
| CAT-03 | Lectura local de los 7 edificios y sus plantas documentadas verificada en laboratorio. |
| CAT-04 | Fichas locales probadas. Fichas interiores verificadas con fixtures. Inventario público interior pendiente. |
| CAT-05 | Búsqueda offline probada en laboratorio. Pendiente el p95 integral en dispositivo. |
| CAT-06 | Selección segura y cálculo JNI comprobados en laboratorio. El APK normal exige accesos exteriores verificados. |
| CAT-07 | Reinicio sin red y reapertura del catálogo comprobados en laboratorio. |
| CAT-08 | Pruebas con fuente simulada verifican uso local durante la actualización y deduplicación. Fuente pública autorizada pendiente. |
| CAT-09 | Transacción implementada. Prueba directa de rollback en SQLite de host. Rollback y commit aprobados en la integración sqflite anterior al paso 40. |
| CAT-10 | Conservación tras fallo, publicación inválida o versión antigua verificada con pruebas del cliente. Rollback SQLite verificado en Android con datos de prueba. Publicador real pendiente. |
| CAT-11 | Contrato disponible. Falta el publicador administrativo. |
| CAT-12 | Diagnósticos de actividad, SQL y memoria registrados abajo. Medir importación, reapertura y p95 integral de búsqueda por separado. Objetivos provisionales ≤2 s para disponibilidad y <200 ms p95. |

## Evidencia acumulada y paso 40

El paso 40D.1 consolida la validación del desarrollador. La fase 4 está
técnicamente validada dentro del alcance implementado y lista para cierre
mediante commit autorizado. La aceptación integral del MVP sigue pendiente.

| Tipo | Evidencia |
|---|---|
| Automatizada, validación final | 129/129 pruebas unitarias y de widgets con el runner estándar de Flutter en Ubuntu, en 15 s. |
| Automatizada, integración anterior | 4/4 pruebas SQLite Android, ejecutadas antes de UX-F4-001. La evidencia acumulada de ambas ejecuciones es de 133 pruebas aprobadas. |
| Análisis y consistencia | `flutter analyze`: 0 errores, 0 advertencias y 30 diagnósticos informativos. Generador del catálogo, KML/GeoJSON y `git diff --check` aprobados. |
| Funcional, laboratorio previo | Integridad SQLite 12/12, búsqueda offline 10/10, fichas de edificios 10/10, selección segura 6/6, navegación nativa experimental 8/8, auditoría nativa 12/12, seguridad del APK normal 8/8 y estabilidad 55/55. |
| Funcional, validación final | Inspección estructural del APK corregido 12/12 y validación manual Android offline de UX-F4-001 10/10. |

Los conjuntos funcionales se solapan y se conservan como matrices separadas.
Las 126 pruebas CLI anteriores al ajuste y la ejecución aislada posterior de
129 pruebas con `flutter_tester` quedan como antecedentes. La ejecución
estándar final cubre la misma suite de 129 pruebas y se registra una sola vez.

### UX-F4-001 y auditoría final Android

Cerrar y Atrás devuelven al usuario a la pantalla de procedencia.
Buscar conserva texto, filtros, resultados y desplazamiento. Mapa conserva
su contexto. «Cómo llegar» abre Mapa con el destino seleccionado y los
accesos exteriores sin verificar siguen bloqueados. La validación de fichas
interiores usa fixtures. El snapshot institucional no contiene espacios
interiores, cubículos ni planos.

La sesión final se registró el **1 de diciembre de 2026 a las 21:31:01 CST**,
en el AVD `potro_mapa` con el usuario Android 10. El PID 18281 se mantuvo
desde el inicio hasta el fin. El arranque COLD registró `TotalTime` de 1970 ms
y `WaitTime` de 1984 ms. Los registros revisados no mostraron coincidencias
críticas, ANR, crashes ni actividad de Valhalla durante la validación UX.
El AVD tenía modo avión activo, Wi-Fi y datos móviles desactivados,
`Active default network: none` y Valhalla HTTP detenido.

La instalación mediante `adb install -r` conservó SQLite y los grafos de ambos
usuarios byte por byte. SQLite ocupa 104 KiB, usa esquema v2 y registra
`PRAGMA integrity_check` en `ok` y `PRAGMA foreign_key_check` sin infracciones.
Su SHA-256 es `1c6f29d7f68d1a906c94746b187c68445cc1cba70a8e08881d748a0ad20acd74`.
Los grafos conservaron 7/7 archivos del usuario 0 y 3/3 del usuario 10.
La auditoría verificó 11/11 respaldos.

### APK normal final y navegación de laboratorio

El APK normal corregido de Android x86_64, debug, usa
`VALHALLA_ENGINE=offline` y `VALHALLA_TEST_ACCESS=false`. El archivo
`build/app/outputs/flutter-apk/app-x86_64-debug.apk` ocupa **123346885 bytes**.
Su SHA-256 es `fa20873a3fa247ececad701235dc03ee47f84eb3094ffcbe88e3ed060847ec2a`.
Coincide con el respaldo `fase4-offline-normal-ux.apk` excluido de Git.

La verificación del desarrollador confirmó firma compatible con el APK
anterior, alineación ZIP de 16 KiB y ausencia de coincidencias al revisar
nombres de posibles archivos de claves. La alineación ZIP cubre el empaquetado.
Quedan pendientes la ejecución en hardware con páginas de 16 KiB y una
auditoría exhaustiva de secretos. El paso 40D.1 comprobó en solo lectura tamaño
y SHA-256, ausencia de entradas ZIP duplicadas, coincidencia del snapshot
empaquetado con su fuente y coincidencia de bibliotecas y grafo de Valhalla
con el APK normal anterior.

En el laboratorio previo, Valhalla nativo calculó DOC-1 a BIB-01 sin Internet
y con Valhalla HTTP detenido (414 m y aproximadamente 5 min). Se usó un APK
experimental con `VALHALLA_TEST_ACCESS=true`, cuyo SHA-256 es
`9d10aa3a551f4464231e05d46babd0d89035ca11a5d10a0ed0119d0a762ec576`.
El APK normal anterior sigue respaldado como `fase4-offline-normal.apk`
con SHA-256 `15f943e2bdf750da109bbeec8745fc7fcd88530deb297f57f32f2b737e3a541f`.
El APK experimental permanece excluido de distribución.

### Rendimiento diagnóstico

El benchmark de SQL se ejecutó en Ubuntu con SQLite 3.46.1. Incluyó
19/19 escenarios (4 con filas y 15 vacíos), 20 iteraciones de calentamiento
y 200 medidas por escenario (3.800 en total). El mayor p95 fue 0,017673 ms
y la máxima latencia individual 0,064281 ms. Estas cifras cubren consultas
SQL en host. El p95 integral de la búsqueda Android sigue pendiente.

En debug, Android API 34 x86_64 y páginas de 4096 bytes, el arranque completo
de Android registró 3053 ms la primera vez sin red, 2627 ms la segunda,
2854 ms con el APK experimental y 1970 ms con el APK normal corregido.
Las mediciones provienen de sesiones distintas. La duración aislada de
inicialización del catálogo sigue pendiente y las diferencias entre
arranques carecen de evidencia causal atribuible al ajuste UX.

El PSS inicial fue 411,21 MiB. Pasó de 418,19 MiB a 430,54 MiB durante
55 interacciones (+12,35 MiB, 2,95 %) y quedó cerca de 430,64 MiB en reposo.
El RSS pasó de 527,68 a 542,87 MiB. El PID 16372 se conservó. En 5072 líneas
de registro hubo cero coincidencias críticas y el buffer de cierres estaba
vacío. Se conservaron SQLite y los grafos. Las muestras finales de CPU en
reposo fueron 0,0 %, 0,0 % y 0,5 %.

Android contó 1689 fotogramas adicionales, 215 con jank (12,73 % del
intervalo y 19,73 % acumulado). Los percentiles observados fueron p50 16 ms,
p90 17 ms, p95 21 ms y p99 81 ms. Son métricas gráficas de Android debug.
Queda por evaluar PERF-001 (jank) y PERF-002 (fotogramas omitidos al arrancar)
en profile en dispositivo. Las cifras no acreditan ausencia de fugas,
rendimiento ARM64 ni 60 FPS de Flutter.

Durante la validación UX-F4-001, el PSS pasó de 391519 a 450007 KiB
(+57,12 MiB, aproximadamente 14,94 %) y el RSS de 504344 a 565036 KiB
(+59,27 MiB). Dos muestras delimitan el incremento observado, insuficiente
para diagnosticar una fuga. Las mediciones controladas de memoria siguen
pendientes en P1, junto con PERF-001 y PERF-002.

SQLite sigue siendo la fuente primaria local. El snapshot empaquetado usa
esquema 1, versión 1, con 7 edificios, 7 pisos y 10 tipos. La sincronización
real depende de un publicador autorizado. [Prioridades del MVP y alcance de 3C.6](NAVEGACION_OFFLINE.md#prioridad-y-secuencia-del-mvp-android).
