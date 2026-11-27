# Potro Mapa — Mapa interactivo de la UPP

Aplicación móvil desarrollada con **Flutter** y **Supabase** para consultar la
ubicación de los edificios y espacios de la Universidad Politécnica de Pachuca
(UPP). El mapa dibuja el perímetro real del campus a partir del KML, muestra un
pin por edificio y permite buscar aulas, laboratorios, biblioteca, cafetería,
sanitarios y oficinas.

## Funcionalidades

- **Mapa interactivo** con `flutter_map` + OpenStreetMap.
  - Perímetro del campus con los vértices A–F del KML.
  - Pines de DOC‑1, DOC‑2 y BIB‑01 con selección y centrado automático.
  - Controles de acercar, alejar y recentrar.
  - Carrusel inferior con los edificios del catálogo.
- **Búsqueda de espacios**
  - Campo de texto con *debounce* (350 ms) para no consultar en cada tecla.
  - Chips de categoría combinables con el texto.
  - Sugerencias iniciales del catálogo y estados de carga, vacío y error.
- **Ficha de espacio**
  - Categoría, estado, edificio, nivel, capacidad, descripción y accesos.
  - Acciones para ver el espacio en el mapa y reportar información.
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
│   ├── busqueda/          # buscador, filtros y sugerencias
│   ├── espacio/           # ficha de detalle de un espacio
│   └── info/              # información y privacidad
└── main.dart
```

- **Estado:** Riverpod 3 (`Notifier` / `AsyncNotifier`).
- **Navegación:** `go_router` 18 con `StatefulShellRoute.indexedStack`.
- **Datos:** Supabase (`supabase_flutter`), tres esquemas:
  `catalogo`, `navegacion` y `plataforma`.
- **Mapa:** `flutter_map` 8 y `latlong2`.

## Requisitos

- Flutter 3.50 o superior.
- Emulador o dispositivo Android (la app se probó en Android 14 / API 34).
- Proyecto de Supabase con las tablas y políticas del repositorio.

## Configuración local

1. Copia `.env.example` a `config.env` en la raíz del proyecto.
2. Completa las variables:

   ```env
   SUPABASE_URL=https://<proyecto>.supabase.co
   SUPABASE_ANON_KEY=<clave anon pública>
   MAPBOX_ACCESS_TOKEN=<opcional>
   ```

3. No subas `config.env` al repositorio. La app solo necesita la clave
   **anon**; nunca incluyas una clave `service_role`.

> `config.env` se empaqueta como asset porque Flutter 3.50 para Android no
> incluye `.env` de forma fiable. El archivo está en `.gitignore`.

## Base de datos

Ejecuta los scripts **en este orden** desde *Supabase → SQL Editor → New query*:

| Orden | Archivo | Qué hace |
|---|---|---|
| 1 | [`docs/modelo-datos.sql`](docs/modelo-datos.sql) | Crea esquemas, tablas, enums, índices, RLS y GRANT. |
| 2 | [`docs/datos-iniciales.sql`](docs/datos-iniciales.sql) | Siembra tipos, 4 edificios, pisos reales, 6 nodos del perímetro y 3 espacios. |
| 3 | [`docs/ajustar-pisos.sql`](docs/ajustar-pisos.sql) | Corrige bases que ya tenían 3 pisos genéricos por edificio. Es idempotente. |
| 4 | [`docs/datos-ampliados.sql`](docs/datos-ampliados.sql) | Agrega 24 espacios de ejemplo (27 en total). Es idempotente. |
| 5 | [`docs/datos-navegacion.sql`](docs/datos-navegacion.sql) | Crea las aristas del grafo peatonal del perímetro. |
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
flutter run -d emulator-5554
```

Para comprobar el análisis y las pruebas:

```bash
dart analyze lib
flutter test
```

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
- Pulsa el botón de refrescar en la barra superior.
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

Proyecto académico de la Universidad Politécnica de Pachuca. Teselas del mapa:
© OpenStreetMap contributors.
