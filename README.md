# Potro Mapa — Mapa interactivo de la UPP

Aplicación móvil desarrollada con **Flutter** y **Supabase** para consultar la
ubicación de los edificios y espacios de la Universidad Politécnica de Pachuca
(UPP). El mapa dibuja el perímetro real del campus a partir del KML, muestra un
pin por edificio y permite buscar aulas, laboratorios, biblioteca, cafetería,
sanitarios y oficinas.

## Funcionalidades

- **Mapa interactivo** con el SDK oficial de Mapbox en Android e iOS. Linux se usa para desarrollo y procesamiento geográfico.
  - Perímetro del campus con los vértices A–F del KML.
  - Pines de edificios del catálogo local con selección y centrado automático.
  - Controles de cámara, capas y ubicación puntual bajo demanda.
  - El pin, el carrusel y la búsqueda abren el panel de plantas. Los espacios se consultan al expandir una planta o buscar dentro del edificio. Cerrar la ficha o pulsar Atrás conserva la pestaña de origen, incluidos los filtros y el desplazamiento de Buscar. «Ver en el mapa» y «Cómo llegar» abren Mapa.
- **Búsqueda del campus**
  - Campo de texto con *debounce* (275 ms) para no consultar en cada tecla.
  - Coincidencias parciales en SQLite sin distinguir mayúsculas ni acentos, con filtros por categoría. El inventario inicial incluye edificios y plantas. Las fichas interiores requieren un inventario público verificado.
  - Sugerencias iniciales del catálogo y estados de carga, vacío y error.
- **Ficha de espacio**
  - Categoría, estado, edificio, nivel, capacidad, descripción y accesos.
  - Acciones para abrir el edificio en el mapa, preparar el destino y reportar información. Se muestran indicaciones interiores textuales cuando están registradas.
- **Cómo llegar** permite elegir la ubicación actual o buscar un edificio de origen. Solo la opción GPS solicita permiso, en primer plano. Las rutas esperan accesos exteriores verificados y un motor peatonal.
- **Navegación**
  - Barra inferior con tres ramas: **Mapa**, **Buscar** e **Info**.
  - Pantallas de detalle y privacidad a pantalla completa.
  - Rutas con `go_router` y estado conservado por rama.
- **Diseño institucional** Material 3 con la paleta UPP:
  morado `#49176D`, dorado `#AC7E3E`.

## Estructura real del campus

| Edificio | Código | Niveles |
|---|---|---|
| Edificio de Docencia 1 | `DOC-1` | 2 — Planta Baja, Planta Alta |
| Biblioteca | `BIB-01` | 2 — Planta Baja, Planta Alta |
| Edificio de Docencia 2 | `DOC-2` | 3 — Sótano (−1), Planta Intermedia (1), Segundo Piso (2) |
| Campus UPP | `CAMPUS` | 1 nivel contenedor del perímetro |

## Arquitectura

Organización *feature-first* con separación por capas y MVVM:

```
lib/
├── core/                  # tema, router, errores, widgets y utilidades
├── features/
│   ├── mapa/              # dominio, datos, viewmodel y pantalla del mapa
│   ├── catalogo/          # snapshot, SQLite y actualización del catálogo
│   ├── busqueda/          # buscador, filtros y sugerencias
│   ├── espacio/           # ficha de detalle de un espacio
│   └── info/              # información y privacidad
└── main.dart
```

- **Estado:** Riverpod 3 (`Notifier` / `AsyncNotifier`).
- **Navegación:** `go_router` 18 con `StatefulShellRoute.indexedStack`.
- **Datos:** SQLite para las consultas al campus desde el primer arranque. El [catálogo offline](docs/arquitectura/CATALOGO_OFFLINE.md) admite actualizaciones desde una publicación pública versionada.
- **Mapa:** `mapbox_maps_flutter` 3.36.0, como único renderizador. Las capas del campus se entregan al SDK como GeoJSON y el catálogo se consulta mediante el ViewModel de Riverpod.

## Requisitos

- Flutter 3.47 y Dart 3.13 como mínimos de las dependencias fijadas. Esta fase se verificó con Flutter 3.50.0 y Dart 3.14.0.
- Android API 21 como mínimo del SDK de Mapbox. Gradle usa el mínimo de Flutter y el manifiesto ya concede acceso a Internet.
- iOS requiere macOS con Xcode para compilar. El proyecto generado usa iOS 15 y Swift Package Manager.
- [Requisitos oficiales de Mapbox para Flutter](https://docs.mapbox.com/flutter/maps/api/latest/).
- Proyecto de Supabase con las tablas y políticas del repositorio.

## Configuración local

1. Copia `.env.example` a `config.env` en la raíz del proyecto.
2. Completa las variables:

   ```env
   SUPABASE_URL=https://<proyecto>.supabase.co
   SUPABASE_ANON_KEY=<clave anon pública>
   MAPBOX_ACCESS_TOKEN=<token público pk.>
   ```

3. Mantén `config.env` fuera del repositorio. El archivo se empaqueta como asset y su contenido queda accesible al cliente. Incluye solo la clave **anon** de Supabase y el token público de Mapbox.

El parámetro `--dart-define=MAPBOX_ACCESS_TOKEN="$MAPBOX_ACCESS_TOKEN"` tiene prioridad sobre el valor del archivo. El buscador permanece disponible cuando falta el token.

## Datos geográficos

`docs/UPP.kml` es la fuente original. Regenera y verifica los archivos versionados con Python 3.

```bash
python3 tools/kml_a_geojson.py
python3 tools/kml_a_geojson.py --check
```

| Archivo en `assets/geo/` | Contenido |
| --- | --- |
| `campus_boundary.geojson` | Polígono del campus |
| `buildings.geojson` | Siete puntos y siete polígonos |
| `access_points.geojson` | Diez entradas y salidas registradas en el KML |
| `points_of_interest.geojson` | Los seis vértices de referencia A–F |

Cada entidad conserva el identificador del KML. `site_id` relaciona puntos,
polígonos y accesos. `building_code` contiene un código existente en Supabase
cuando se conoce. La conversión usa posiciones 2D en orden longitud, latitud.

Mapbox dibuja el perímetro y los polígonos de edificios. Los pines del catálogo
usan las coordenadas del inventario local y, cuando faltan, el punto GeoJSON del mismo
código. Los accesos esperan verificación de campo antes de usarse para routing.
Los dos puntos de la segunda planta de la biblioteca están identificados con
`level: 2` y `routing_destination: false`.

## Base de datos

Ejecuta los scripts **en este orden** desde *Supabase → SQL Editor → New query*:

| Orden | Archivo | Qué hace |
|---|---|---|
| 1 | [`docs/modelo-datos.sql`](docs/modelo-datos.sql) | Crea esquemas, tablas, enums, índices, RLS y GRANT. |
| 2 | [`docs/datos-iniciales.sql`](docs/datos-iniciales.sql) | Siembra tipos, 4 edificios, pisos reales, 6 nodos del perímetro y 3 espacios. |
| 3 | [`docs/ajustar-pisos.sql`](docs/ajustar-pisos.sql) | Corrige bases que ya tenían 3 pisos genéricos por edificio. Es idempotente. |
| 4 | [`docs/datos-ampliados.sql`](docs/datos-ampliados.sql) | Agrega 24 espacios de ejemplo (27 en total). Es idempotente. |
| 5 | [`docs/datos-navegacion.sql`](docs/datos-navegacion.sql) | Crea aristas provisionales entre vértices del perímetro. |
| 6 | [`docs/exponer-esquemas.sql`](docs/exponer-esquemas.sql) | Expone `catalogo` y `navegacion` en PostgREST y concede lectura. |
| 7 | [`docs/rpc-campus.sql`](docs/rpc-campus.sql) | Crea las funciones `buscar_espacios`, `espacio_detalle` y `resumen_campus` (plan B). |
| 8 | [`docs/verificacion.sql`](docs/verificacion.sql) | Solo lectura: valida conteos, pisos, duplicados y RPC. |

Al terminar, la verificación debe reportar:

```
tipos_espacio 6 | edificios 4 | pisos 8 | espacios 27 | nodos 6 | aristas 30
```

## Ejecutar la app

```bash
flutter pub get
flutter emulators --launch micro_ai
flutter devices
flutter run -d emulator-5554
```

Para comprobar el análisis y las pruebas:

```bash
flutter analyze
flutter test
flutter build apk --debug
python3 tools/kml_a_geojson.py --check
```

En macOS con Xcode, usa `flutter build ios --simulator` para verificar la compilación iOS.

## Preparación offline y rutas

`RoutingService` recibe un origen GPS reciente o un acceso exterior confirmado
de un edificio. El destino de catálogo se mantiene separado del punto de
llegada. La geometría calculada alimenta la capa de ruta de Mapbox. La
[validación de fase 4](docs/arquitectura/CATALOGO_OFFLINE.md#evidencia-acumulada-y-paso-40)
cubre el catálogo SQLite y la experiencia sin red en Android x86_64. El cálculo
experimental con Valhalla nativo se probó por separado. El mapa visual desde
el primer arranque offline corresponde a la fase 5.

Para evaluar FTS5 con SQLite del dispositivo, ejecuta
`CREATE VIRTUAL TABLE temp.fts_probe USING fts5(texto, tokenize='unicode61 remove_diacritics 2')`
en Android e iOS. La compilación de SQLite determina si dispone del módulo.
Comprueba el tamaño del índice y las coincidencias por prefijo y fragmento
con datos representativos. [Documentación de SQLite FTS5](https://www.sqlite.org/fts5.html)

## Solución de problemas

### `PGRST106: Invalid schema: catalogo`

El esquema no está expuesto en la API REST. Ejecuta
[`docs/exponer-esquemas.sql`](docs/exponer-esquemas.sql) y reinicia la app.

### `42501: permission denied for schema navegacion`

Faltan los `GRANT` de lectura. El mismo script los incluye:

```sql
GRANT USAGE ON SCHEMA catalogo TO anon, authenticated;
GRANT USAGE ON SCHEMA navegacion TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA catalogo TO anon, authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA navegacion TO anon, authenticated;
```

### El mapa no muestra edificios

- Revisa que `catalogo.edificios` tenga coordenadas `lat`/`lng`.
- Si falla la consulta, pulsa **Reintentar catálogo**.
- Confirma que los edificios tengan `activo = true`.

### La app abre pero el buscador está vacío

Ejecuta [`docs/datos-ampliados.sql`](docs/datos-ampliados.sql) para cargar los
27 espacios de ejemplo y vuelve a abrir la pestaña **Buscar**.

## Documentación adicional

- [`docs/GUIA-PRESENTACION.md`](docs/GUIA-PRESENTACION.md): guion de demo y
  puntos clave para la presentación.
- [`docs/modelo-datos.sql`](docs/modelo-datos.sql): DDL canónico.
- [`docs/UPP.kml`](docs/UPP.kml): perímetro del campus.

## Créditos

Proyecto académico de la Universidad Politécnica de Pachuca. La atribución cartográfica se muestra en el mapa.
