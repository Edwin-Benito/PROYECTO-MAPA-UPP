# AGENTS — Potro Mapa

> Compact instructions for future OpenCode sessions. If an agent would likely miss it without help, it's included.

---

## 🛠️ Setup & First Run

| Step | Command | Why it matters |
|---|---|---|
| `flutter pub get` | Installs all deps (including `flutter_dotenv`, `supabase_flutter`, `go_router`, `riverpod`) | **Must run before anything else** |
| Copy `.env.example` → `config.env` and fill in values | `config.env` is the asset loaded at runtime via `flutter_dotenv`; the real `SUPABASE_URL` and `SUPABASE_ANON_KEY` are required | Without this, `AppConfig.init()` throws `StateError` |
| `flutter run -d <device>` | Launches the app on emulator/device | Example: `flutter run -d emulator-5554` |

**⚠️ Critical**: `config.env` is in `.gitignore`. Never commit it. The app only needs the **anon** key; never use a `service_role` key.

---

## Mobile targets

- Distribute Android and iOS only. Linux is used for development and geographic processing. Mapbox is the sole renderer.
- Reuse existing `go_router` routes and Riverpod providers. Load real floors per building and fetch spaces on expansion. Keep `BusquedaRepository` independent of Supabase.
- Request location in the foreground on user action. The building-origin picker requires no permission. Keep unverified entrances out of routing and use `RoutingService` for the future Valhalla adapter.
- Preserve `docs/UPP.kml`, `assets/geo/` and the converter. Verify with `python3 tools/kml_a_geojson.py --check`.
- Validate with `flutter build apk --debug` and `flutter emulators --launch micro_ai`. Validate iOS on macOS with Xcode.

## 🗄️ Database (Supabase)

The mobile app reads its [versioned local catalog](docs/arquitectura/CATALOGO_OFFLINE.md) without connecting to Supabase. The following SQL instructions describe the legacy backend setup.

Eight SQL scripts must be executed **in order** from the Supabase SQL Editor:

1. `docs/modelo-datos.sql` — schemas, tables, enums, indices, RLS, GRANT
2. `docs/datos-iniciales.sql` — types, 4 buildings, real floors, 6 perimeter nodes, 3 spaces
3. `docs/ajustar-pisos.sql` — corrects buildings that already had 3 generic floors (idempotent)
4. `docs/datos-ampliados.sql` — 24 example spaces (27 total); idempotent
5. `docs/datos-navegacion.sql` — legacy perimeter edges, excluded from routing
6. `docs/exponer-esquemas.sql` — exposes `catalogo` and `navegacion` in PostgREST + read GRANTs
7. `docs/rpc-campus.sql` — functions `buscar_espacios`, `espacio_detalle`, `resumen_campus`
8. `docs/verificacion.sql` — read-only validation (counts, floors, duplicates, RPC)

**Expected verification output:**
```
tipos_espacio 6 | edificios 4 | pisos 8 | espacios 27 | nodos 6 | aristas 30
```

**Common gotchas:**
- `PGRST106: Invalid schema: catalogo` → schema not exposed. Run `exponer-esquemas.sql` and restart the app.
- `permission denied for schema navegacion` → missing GRANTs. The `exponer-esquemas.sql` script includes them.
- Empty search results → run `datos-ampliados.sql` to load the 27 sample spaces.

---

## 📦 Project Structure

```
lib/
├── core/           # theme, router, error handling, di, utils, config
│   ├── tema/       # institutional UPP palette (morado #49176D, dorado #AC7E3E)
│   ├── router/     # go_router 18 with StatefulShellRoute.indexedStack
│   ├── di/         # Riverpod providers (appConfig, supabaseClient, appRouter)
│   ├── config/     # AppConfig.loadFromAsset(config.env) + validation
│   ├── errores/    # Failure class + mensajeAmigableError() i18n mapping
│   └── utils/      # etiquetas.dart: categoria, estado, nivel formatting
├── features/       # feature-first: mapa, busqueda, espacio, info
│   ├── mapa/       # dominio, datasource Supabase, repository impl, viewmodel, screen
│   ├── busqueda/   # buscador con debounce (275 ms), chips, sugerencias
│   ├── espacio/    # ficha de detalle de un espacio
│   └── info/       # información y privacidad
└── main.dart       # entrypoint: WidgetsFlutterBinding → AppConfig.init → ProviderScope → catálogo SQLite
```

**Key conventions:**
- **Feature-first**: all files for a feature live under `lib/features/<feature>/`
- **MVVM + Riverpod**: `viewmodels` hold `Notifier`/`AsyncNotifier`; widgets read via `ref.watch`
- **Navigation**: `go_router` with `StatefulShellRoute.indexedStack` preserving tab state. Push building and space details over the current branch. Close and Android Back pop the detail. Only explicit map or route actions switch to Mapa.
- **Categories**: `kCategoriasEspacio` in `etiquetas.dart` must match the CHECK constraint in the DB (no accents, lowercase)

---

## ✅ Verification Commands

| Goal | Command |
|---|---|
| Static analysis | `flutter analyze` |
| Run all unit tests | `flutter test` |
| Specific test file | `flutter test test/<path>` |

---

## 🧪 Testing Quirks

- Unit tests live under `test/` and use `flutter_test`
- DTO tests verify `fromJson`/`toJson`/`toEntity`/`fromEntity` round-trips for `edificio` and `espacio_detalle`
- `mensajeAmigableError` translates PostgREST codes (`PGRST106`, `42501`) into user-friendly messages + SQL file references
- Unit and widget tests override catalog providers and the location channel. Smoke tests use Supabase and a public Mapbox token.

---

## 📝 Conventions & Gotchas

- **Category keys** in `etiquetas.dart` (`aula`, `laboratorio`, `biblioteca`, `cafeteria`, `sanitario`, `oficina`) must match the DB CHECK constraint exactly (lowercase, no accents). `normalizarCategoria()` trims and lowercases input.
- **Level labels** in `etiquetas.dart`: DOC-2 uses `-1` for Sótano, `1` for Planta Baja/Intermedia, `2+` for upper floors.
- **Error messages** reference `docs/` SQL files — agents should know the doc structure.
- **Mapa buildings** must have `lat`/`lng` coordinates and `activo = true`; otherwise no pins appear.
- **Search debounce** is 275 ms in the busqueda feature.

---

## 📚 Related Sources (trust these over prose)

- `README.md` — full app description, functionalies, campus structure, DB setup
- `analysis_options.yaml` — analyzer config; `exclude: build/**, android/**, ios/**`
- `pubspec.yaml` + `pubspec.lock` — dependency exact versions
- `config.env` (local only) and `.env.example` — env var source of truth
- `docs/*.sql` — database schema and seed scripts (authoritative order)
- `lib/core/tema/tema.dart` — color palette constants
- `lib/core/router/app_router.dart` — route definitions
- `lib/core/utils/etiquetas.dart` — category/state/level formatting helpers
