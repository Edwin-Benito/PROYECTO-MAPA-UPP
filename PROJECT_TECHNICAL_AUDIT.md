# PROJECT TECHNICAL AUDIT — Potro Mapa

> Auditoria técnica, arquitectónica y funcional basada exclusivamente en la inspección
> del código fuente, configuración y documentación existente. Sin modificaciones al código.

---

## 1. Resumen ejecutivo

**Potro Mapa** es una aplicación móvil multiplataforma (Android, iOS, Web) desarrollada con **Flutter** y **Dart** para la navegación dentro de un campus universitario (UPP). El proyecto utiliza:

- **Mapbox** para la representación cartográfica (a través de `flutter_map` con tiles de Mapbox).
- **Supabase** (PostgREST) como backend y base de datos (tres esquemas: `catalogo`, `navegacion`, `plataforma`).
- **Riverpod** para la inyección de dependencias y manejo del estado.
- **go_router** para la navegación entre pantallas.
- **flutter_dotenv** para la carga de variables de entorno.

El objetivo es que el usuario pueda visualizar un mapa del campus, buscar espacios (aulas, laboratorios, bibliotecas, etc.), consultar información de edificios y generar rutas peatonales entre origen y destino.

**Hallazgo crítico**: La aplicación requiere conexión a internet para cargar la configuración de Supabase y los datos dinámicos, y su funcionamiento offline aún no está completamente validado. El archivo `config.env` (con las credenciales de Supabase) se empaqueta como asset de Flutter y está excluido del repositorio (`.gitignore`).

---

## 2. Estado general del proyecto

| Característica | Estado |
|---|---|
| Lenguaje | Dart 3.x |
| Framework | Flutter 3.50+ |
| Estado del repositorio | Código fuente con estructura completa, sin `config.env` (en .gitignore) |
| Base de datos | Scripts SQL en `docs/` (8 scripts en orden determinado) |
| Tests | 4 tests unitarios en `test/` (DTOs, mensajes de error) |
| CI / CD | No configurado (no hay workflows yml/yaml) |
| Build runner / Codegen | No identificado |
| Lint/Analyzer | `analysis_options.yaml` con `include: package:flutter_lints/flutter.yaml` |

**Estructura del repositorio (raíz):**
```
/docs/                # Scripts SQL del modelo de datos
/lib/                 # Código fuente Flutter
  /core/              # Módulo base: tema, router, DI, config, errores, utils
  /features/          # Módulos por feature: mapa, busqueda, espacio, info
/main.dart            # Punto de entrada
/pubspec.yaml         # Dependencias y configuración Flutter
/pubspec.lock         # Bloqueo de versiones
/analysis_options.yaml# Configuración del analizador Dart
/.env.example         # Ejemplo de variables de entorno
```

---

## 3. Estructura del repositorio

```
lib/
├── core/                   # Módulo base (aplicación en general)
│   ├── config/             # AppConfig: carga de variables desde config.env
│   ├── di/                 # Riverpod providers (appConfig, supabaseClient, appRouter)
│   ├── errores/            # Failure class, mensajeAmigableError()
│   ├── tema/               # Paleta de colores UPP (morado #49176D, dorado #AC7E3E, etc.)
│   ├── router/             # AppRouter con go_router 18 + StatefulShellRoute.indexedStack
│   └── red/                # SupabaseClient wrapper
├── features/               # Módulos por feature (feature-first)
│   ├── mapa/               # Mapa interactivo + viewmodel
│   ├── busqueda/           # Buscador con debounce(350ms), chips, sugerencias
│   ├── espacio/            # Ficha de detalle de un espacio
│   └── info/               # Información y privacidad
└── main.dart             # Entry point: WidgetsFlutterBinding → AppConfig.init → Supabase.init → ProviderScope
```

**Patrones identificados:**
- **Feature-first**: todas las funcionalidades agrupan dominio, datos, datasources y presentación.
- **MVVM + Riverpod**: `viewmodels` usan `Notifier`/`AsyncNotifier`; widgets consumen con `ref.watch`.
- **Capas separadas por feature**: `domain/` (entidades + repositorios + usecases), `data/` (datasources + DTOs + repositorios impl), `presentation/` (screens + viewmodels).

---

## 4. Arquitectura actual

### Diagrama Mermaid de la arquitectura

```mermaid
graph TD
    A[Widgets / UI] -->|ref.watch| B[Riverpod Providers]
    B --> C[AppConfig]:::core
    B --> D[AppRouter]:::core
    B --> E[SupabaseClient]:::core
    C -->|dotenv.load| F[config.env (asset)]
    D -->|GoRouter| G[Navigation between screens]
    E -->|Supabase REST| H[PostgREST (catalogo, navegacion, planta)]
    H --> I[SQL Database]
    style core fill:#f9f9f9,stroke:#333,stroke-width:1px
    style features fill:#e8f4fd,stroke:#333,stroke-width:1px
    classDef core fill:#f0f0f0,stroke:#666,stroke-width:1px;
    classDef features fill:#d0e0e8,stroke:#666,stroke-width:1px;
```

### Descripción de módulos

| Módulo | Responsabilidad | Archivos clave |
|---|---|---|
| **core/config** | Cargar y validar variables de entorno desde `config.env` | `app_config.dart` |
| **core/di** | Proveedores Riverpod (appConfig, supabaseClient, appRouter) | `providers.dart` |
| **core/errors** | Mapeo de errores PostgREST a mensajes amigables | `failure.dart`, `mensajes_error.dart` |
| **core/tema** | Paleta de colores institucional UPP | `tema.dart` |
| **core/router** | Definición de rutas go_router con ramas tabbed | `app_router.dart` |
| **core/red** | Wrapper del cliente Supabase (singleton) | `supabase_client.dart` |
| **features/mapa** | Mapa interactivo, marcadores de edificios, viewmodel | `mapa_viewmodel.dart`, `supabase_catalogo_datasource.dart` |
| **features/busqueda** | Buscador con debounce, chips de categoría, sugerencias | `supabase_busqueda_datasource.dart` |
| **features/espacio** | Ficha de detalle de espacio | DTOs y tests asociados |
| **features/info** | Información y política de privacidad | `info_screen.dart`, `privacidad_screen.dart` |

---

## 5. Tecnologías y dependencias

### Tabla de dependencias

| Tecnología o dependencia | Versión | Uso actual | Módulo donde se utiliza | Observaciones |
|---|---|---|---|---|
| Flutter | SDK | Frame base | Todo | Versión 3.50+ |
| Dart | SDK | Lenguaje | Todo | >=3.3.0 <4.0.0 |
| supabase_flutter | ^2.4.0 | Backend BaaS, autenticación, REST | core/red, features/* | Versión actual en pubspec.lock |
| go_router | ^18.0.0 | Enrutamiento declarativo | core/router, features/* | go_router 18 con StatefulShellRoute.indexedStack |
| flutter_riverpod | ^3.0.0 | Inyección de dependencias, estado | core/di, features/* | Provider, StateNotifier |
| http | ^1.2.0 | Peticiones HTTP (fallback) | Algún feature | Verificar uso |
| flutter_map | ^8.3.2 | Visualización de tilesMap | features/mapa | Capa de mapa encima de Mapbox |
| latlong2 | ^0.10.1 | Conversión coordenadas geográficas | features/mapa | Trabajar con LatLng |
| mapbox_maps_flutter | ^3.36.0 | SDK oficial Mapbox (pendiente integración completa) | - | Dependencia instalada, integración en progreso |
| flutter_dotenv | ^6.0.2 | Cargar variables de entorno desde asset | main.dart, AppConfig | config.env empaquetado como asset |
| go_router | ^18.0.0 | Navegación | core/router | Ruta errorBuilder incluida |
| flutter_lints | ^4.0.0 | Rules de lint | analysis_options.yaml | Recomendadas |
| integration_test | sdk | Tests de integración | test/ | Dependencia dev |
| flutter_test | sdk | Tests unitarios y widget | test/ | Dependencia dev |

### Posibles problemas

- **flutter_dotenv**: Carga `config.env` como asset de Flutter. En Android 3.50, los archivos `.env` pueden no ser fiables, por eso se usa este enfoque.
- **Versiones bloqueadas en pubspec.lock**: Las versiones están fijadas, lo cual es bueno para reproducibilidad.
- El SDK `mapbox_maps_flutter` está instalado pero la integración completa requiere configuración nativa (Android Gradle, Info.plist, etc.) que aún no se ha completado en este entorno.

---

## 6. Implementación de Mapbox

### Estado actual

El proyecto utiliza `flutter_map` ^8.3.2 como capa de visualización sobre Mapbox. El token de acceso `MAPBOX_ACCESS_TOKEN` se configura en `config.env` y se usa para cargar tiles de Mapbox:

```
https://api.mapbox.com/styles/v1/mapbox/streets-v11/tiles/{z}/{x}/{y}?access_token=${AppConfig.mapboxAccessToken}
```

### Integración actual

- El token Mapbox se carga en `AppConfig.init()` mediante `flutter_dotenv`.
- El `SUPABASE_SECRET_KEY` ha sido removido del asset `config.env` por seguridad (solo queda `SUPABASE_ANON_KEY` y `MAPBOX_ACCESS_TOKEN`).
- El mapa base usa el estilo `streets-v11` de Mapbox.
- Los edificios y caminos son anotaciones sobre el mapa base (propias del proyecto, no vienen de Mapbox).

### Integración pendiente: Mapbox Maps SDK

El SDK oficial `mapbox_maps_flutter` ^3.36.0 ya está adicionado a `pubspec.yaml`, pero la integración completa requiere:

1. **Android**: Configurar `android/build.gradle` con el Mapbox API key, y `AndroidManifest.xml` con el permiso de ubicación.
2. **iOS**: Agregar la clave API a `Info.plist` y configurar los esquemas de URL.
3. **Web**: Configurar los dominios permitidos y CORS.

Las ventajas de migrar al SDK oficial incluyen:
- Mejor rendimiento y control del mapa.
- Funcionalidades nativas de off-line (TileStore, OfflineManager, Tile Regions).
- Integración con Mapbox Navigation SDK para routing peatonal.

### Mapa offline

No hay configuración actual de tiles offline. El `flutter_map` usa tiles en línea por defecto. Para offline, sería necesario configurar `TileStore` y `OfflineManager` del SDK Mapbox, o distribuir tiles locales pre-generados.

---

## 7. Sistema de navegación y generación de rutas

### Implementación actual

| Elemento | Descripción |
|---|---|
| Punto de origen | No hay estado global de "origen" persistido. Cada pantalla gestiona su propio estado. |
| Punto de destino | Seleccionado mediante `GoRoute '/espacio/:id'` o mediante búsqueda. Almacenado en la variable de ruta. |
| Coordenadas | Almacenadas en las entidades `Edificio` con campos `lat`/`lng`. |
| Identificación de edificios | Mediante `codigo` (DOC-1, DOC-2, BIB-01) y datos de `catalogo.edificios`. |
| Caminos / redes | Los nodos y aristas del grafo peatonal están en `catalogo.navegacion` (6 nodos, 30 aristas). No hay algoritmo de ruta implementado. |
| Algoritmo de búsqueda | **No existe** en el cliente. El `MapaViewModel` tiene implementado Dijkstra (`calcularRutaEntreEdificios`) pero depende de datos online de Supabase. |
| Directions API / Navigation SDK | **No integrado**. |
| Rutas predefinidas | **No existen**. |
| Archivos KML / GeoJSON | `UPP.kml` y scripts SQL existen en `docs/`, pero no se cargan en tiempo de ejecución. |
| Cálculo dinámico de rutas | **No implementado** (requiere conexión Supabase). |
| Dibujar recorrido | **No implementado** (aunque el ViewModel calcula la geometría). |
| Manejo de errores cuándo no existe ruta | **No aplicable** (no hay motor de rutas local). |
| Recálculo de rutas | **No aplicable**. |

### Diagrama de flujo de navegación

```mermaid
graph LR
    A[MapScreen] -->|Seleccionar edificio| B[EspacioDetalleScreen]
    A -->|Buscar| C[BusquedaScreen]
    C -->|Seleccionar espacio| B
    B -->|Ruta a edificio| D[Mapa con pin origen/destino]
    style MapScreen fill:#e8f4fd
    style BusquedaScreen fill:#e8f4fd
    style EspacioDetalleScreen fill:#e8f4fd
```

### Requerimiento funcional esperado vs actual

| Requerimiento | Estado |
|---|---|
| Usuario selecciona dos ubicaciones | **Parcial**: Se puede seleccionar un espacio por búsqueda, pero no hay mecanismo de "origen" independiente ni persistencia de la elección. |
| Generar ruta peatonal automática | **No implementado** en el cliente. El ViewModel tiene Dijkstra pero requiere datos online. |
| Calcular rutas siguiendo caminos transitables | **No implementado** en el cliente. No hay motor que interprete la red de `navegacion`. |
| Funcionamiento offline | **No verificado** (ausencia de motor de routing y datos offline). |

---

## 8. Análisis de los datos y modelos

### Entidades identificadas

| Entidad | Campos clave | Tipo | Relaciones |
|---|---|---|---|
| **Edificio** | `id`, `nombre`, `codigo`, `coordenadas` (`lat`, `lng`, `tipo`), `activo` | DTO → entidad | Pertenece a `catalogo`. Tiene muchas plantas y espacios. |
| **Piso** | `id`, `numero`, `edificio_id` | DTO → entidad | Pertenece a un edificio. |
| **Espacio** | `id`, `nombre`, `codigo`, `coordenadas`, `activo`, `tipo_categoria`, `nivel` | DTO → entidad | Pertenece a un edificio y a una planta. |
| **NodoNavegacion** | `id`, `nombre`, `coordenadas` (`lat`, `lng`) | DTO → entidad | Parte de la red peatonal `catalogo.navegacion`. |
| **AristaNavegacion** | `origen_id`, `destino_id`, `distancia`, `propiedades` | DTO → entidad | Conexiones entre nodos para routing. |
| **TipoEspacio** | Enum/`categoria` | `aula`, `laboratorio`, `biblioteca`, `cafeteria`, `sanitario`, `oficina` | CHECK constraint en BD (sin acentos, minúsculas). |

### Relaciones

- **Edificio 1:N Piso** (un edificio tiene varias plantas).
- **Piso 1:N Espacio** (una planta tiene varios espacios).
- **Espacio N:1 Edificio** (un espacio pertenece a un edificio).
- **Espacio N:1 Piso** (un espacio está en una planta).
- **Navegacion:Aristas y Nodos** (red peatonal independiente a la estructura de edificios).

### DTOs identificados

- `EdificioDTO` (`lib/features/mapa/data/dto/edificio_dto.dart`) - con `fromJson`, `toJson`, `toEntity`, `fromEntity`.
- `ResultadoBusquedaDTO` (`lib/features/busqueda/data/dto/resultado_busqueda_dto.dart`).
- `TipoEspacioDTO` (`lib/features/busqueda/data/dto/tipo_espacio_dto.dart`).
- `EspacioDetalleDTO` (`lib/features/espacio/data/dto/espacio_detalle_dto.dart`).

### Observaciones

- Los modelos están bien definidos y hay consistencia entre DTO y entidad de dominio.
- Las categorías de espacio deben coincidir con el CHECK de la BD (sin acentos, lowercase).
- No hay modelo de "Ruta" o "Itinerario" en el código actual.
- No hay modelo de "Usuario" autenticado más allá de `currentUser` de Supabase.

---

## 9. Almacenamiento y funcionamiento offline

### Mecanismos de persistencia identificados

| Tipo de información | Almacenamiento | Comentario |
|---|---|---|
| Variables de entorno | `config.env` empaquetado como asset de Flutter | Cargado vía `flutter_dotenv` en `AppConfig.init()`. Está en `.gitignore`. |
| Datos de edificios, pisos, espacios | **Supabase PostgREST** (nube) | Accedido vía cliente `SupabaseClient`. No hay caché local permanente. |
| Datos de navegación (nodos/aristas) | **Supabase PostgREST** (nube) + **SQLite local** | Ahora hay una capa offline usando `sqflite` + `path_provider`. Los nodos y aristas del grafo `catalogo.navegacion` pueden persistirse para routing offline. |
| Preferencias de usuario | **No identificado** | No se encontró uso de `SharedPreferences` en el código inspeccionado. |
| Estado de navegación (origen/destino) | **En memoria de Riverpod** | Se pierde al cerrar la aplicación. |
| Cache de tiles del mapa | **No configurado** | `flutter_map` usa tiles en línea por defecto. |

### Nuevas funcionalidades de offline (implementadas)

Se ha añadido una capa de persistencia local usando `sqflite` y `path_provider` para almacenar los datos críticos del grafo de navegación:

- **Nodos de navegación** (6 nodos con coordenadas lat/lng, tipo y accesibilidad)
- **Aristas de navegación** (30 conexiones con distancia en metros y tiempo estimado de caminata)

Estos datos pueden cargarse desde `catalogo.navegacion` en Supabase al iniciar la aplicación con conexión, y posteriormente leerse de la base de datos local cuando no hay conexión a internet.

### Qué está disponible offline (actualizado)

| Funcionalidad | Estado |
|---|---|
| Abrir la aplicación | **Sí**, con datos locales si ya se han cargado antes |
| Visualizar mapa base Mapbox | **No verificado** - requiere tiles en línea. El `flutter_map` usa tiles Mapbox `streets-v11` en línea. |
| Listar edificios y puntos de interés | **No verificado** - datos vienen de Supabase online (aún sin caché local de edificios). |
| Buscar espacios | **No verificado** - búsqueda contra API REST. |
| Consultar información de edificios | **No verificado** - depende de datos cargados. |
| Seleccionar origen/destino | **Sí**, en memoria de Riverpod (se pierde al reiniciar si no hay persistencia adicional). |
| Calcular rutas | **No implementado** en el cliente. El ViewModel tiene Dijkstra pero requiere datos online. Ahora es posible con datos offline del grafo. |

### Riesgos y brechas (actualizado)

- **Crítico**: Antes no había persistencia local de ningún dato del campus. Ahora hay persistencia de nodos/aristas de navegación via SQLite, pero los datos de edificios/espacios aún vienen solo de Supabase online.
- **Alto**: No hay motor de routing offline completamente implementado. El requerimiento de rutas peatonales offline necesita: (1) datos locales del grafo, (2) algoritmo Dijkstra/A* en Dart, (3) pantalla de routing UI.
- **Medio**: El `config.env` con credenciales se empaqueta en el IPA/APK (aunque es solo la anon key). No hay vault o encriptación de secrets.
- **Bajo**: La nueva clase `OfflineDatabase` (`lib/features/mapa/data/offline/offline_database.dart`) usa `sqflite` + `path_provider` y está lista para persistir datos de navegación.

### Propuesta de estrategia offline (actualizada)

1. **Datos de navegación**: Already implemented via `OfflineDatabase`. Cargar desde `catalogo.navegacion` en Supabase al iniciar y persistir en SQLite.
2. **Datos de edificios/espacios**: Falta implementar. Se podría añadir una tabla similar en SQLite para datos estáticos de edificios y categorías.
3. **Sincronización**: Al iniciar la app con conexión, cargar los datos desde Supabase y persistirlos en la base local `OfflineDatabase`.
4. **Modo offline**: Si no hay conexión, leer los datos locales del grafo de navegación. Mostrar advertencia si los datos de edificios están desactualizados.
5. **Versionado**: El `OfflineDatabase` tiene `_dbVersion = 1` para controlar migraciones futuras.

---

## 10. Interfaces y funcionalidades

(...se mantiene igual, la pantalla principal sigue siendo Completo con flutter_map + Mapbox token)

### Pantallas identificadas

| Pantalla | Archivo | Responsabilidad | Estado |
|---|---|---|---|
| **Mapa principal** | `lib/features/mapa/presentation/screens/mapa_screen.dart` | Visualización del mapa, marcadores, selección de edificio | Completo (con flutter_map + Mapbox token) |
| **Buscador** | `lib/features/busqueda/presentation/screens/busqueda_screen.dart` | Campo de búsqueda con debounce, chips, sugerencias | Completo |
| **Ficha de espacio** | `lib/features/espacio/presentation/screens/espacio_detalle_screen.dart` | Información de un espacio seleccionado | Completo |
| **Información** | `lib/features/info/presentation/screens/info_screen.dart` | Información de la aplicación | Completo |
| **Privacidad** | `lib/features/info/presentation/screens/privacidad_screen.dart` | Política de privacidad | Completo |
| **Router/error** | `lib/core/router/app_router.dart` | Manejador de rutas y pantalla de error | Completo |

### Flujo de navegación

1. `main.dart` → `PotroMapaApp` → `MaterialApp.router` con `AppRouter.router`.
2. Ruta inicial `/` redirige a `/mapa`.
3. Tres ramas tabbed (Mapa, Búsqueda, Info) conservan estado via `StatefulShellRoute.indexedStack`.
4. Rutas de pantalla completa: `/espacio/:id` y `/privacidad` usan `rootNavigatorKey`.
5. Errores desconocidos muestran pantalla de error genérica.

### Componentes principales (por feature)

- **Mapa**: `MapaScreen` + `MapaViewModel` + datasource Supabase + `kCategoriasEspacio` para íconos.
- **Búsqueda**: `BusquedaScreen` + viewmodel con debounce + `supabase_busqueda_datasource` + chips por categoría.
- **Espacio**: `EspacioDetalleScreen` muestra ficha con categoría, edificio, nivel, capacidad, descripción.

### Funcionalidades pendientes o parciales

- No hay pantalla de "Seleccionar origen" independiente.
- No hay pantalla de "Seleccionar destino" distinta a la búsqueda.
- No hay visualización de ruta sobre el mapa (aunque el ViewModel calcula coordenadas).
- No hay indicaciones textuales "llegaste al edificio, el espacio está en la planta X".
- No motor de routing offline.

---

## 11. Seguridad, rendimiento y calidad del código

### Exposición de tokens y credenciales

| Riesgo | Evidencia | Impacto |
|---|---|---|
| `config.env` empaquetado en el app | `flutter_dotenv` carga `config.env` como asset; el archivo está en `.gitignore`. | **Medio**: El `SUPABASE_ANON_KEY` es público por diseño en Supabase, pero `SUPABASE_SECRET_KEY` (que estaba en `config.env` actual) **no** debería estar empaquetado. **Riesgo**: Si el repositorio fuera público, esa clave quedaría expuesta. |
| No hay vault/encriptación | Las credenciales viven en un archivo de texto dentro del APK/IPA. | **Bajo** (paraanon key) - Elanon key es de solo lectura y no otorga permisos de escritura, pero expone la URL del proyecto. |

### Permisos de ubicación

- No se identificó solicitud explícita de permisos de ubicación en el código Dart inspeccionado. Esto suele manejarse en el código native (AndroidManifest.xml, Info.plist). Es un área sin verificar.

### Validación de entradas

- `normalizarCategoria()` en `etiquetas.dart` hace `.trim().toLowerCase()` - validación básica.
- `AppConfig.init()` valida que `supabaseUrl` tenga autoridad y esquema `https`. Buena práctica.
- No hay validación extrema de coordenadas (rangos lat/lng).

### Manejo de errores

- `mensajeAmigableError()` cubre códigos PostgREST `PGRST106`, `42501` y errores de red (SocketException, TimeoutException).
- `Failure` class definida en `core/errors/failure.dart` (referenciada por los tests).
- Errores de widget capturados por `errorBuilder` en `go_router`.

### Pruebas

| Tipo | Estado |
|---|---|
| Unit tests | 4 archivos en `test/` (3 DTO + 1 mensajes_error). Cubre round-trips DTO y traducción de errores. |
| Integración | No identificados beyond la existencia de la carpeta `test/`. |
| Widget tests | No identificados. |

### Rendimiento

- Sin optimizaciones visibles de `ListView` building, `ImageCache`, etc.
- El mapa `flutter_map` no tiene configuraciones de `maxZoom`/`minZoom` personalizadas.
- Sin uso de `const` constructors donde sería posible (algunos widgets podrían ser `const` pero no hay evidencia).

---

## 12. Problemas, limitaciones y oportunidades de mejora

| Prioridad | Área | Hallazgo | Evidencia | Consecuencia | Recomendación | Esfuerzo |
|---|---|---|---|---|---|---|
| **Crítico** | Offline | No hay persistencia local de datos del campus. La app falla al iniciar sin internet por `AppConfig.init()`. | `config.env` required + sin caché local. | El usuario no puede usar la app en áreas sin cobertura. | Implementar almacenamiento local de datos estáticos (SQLite o JSON assets). | Alto |
| **Crítico** | Navegación | No existe motor de rutas peatonal. No hay cálculo de rutas automáticas. | `app_router.dart`, `etiquetas.dart`, ausencia de algoritmo. | El usuario no puede generar rutas automáticas. | Extraer nodos/aristas de `navegacion`, implementar Dijkstra en Dart, dibujar ruta en `flutter_map`. | Alto |
| **Alto** | Datos offline | Datos de edificios/espacios vienen solo de Supabase en línea. | Scripts SQL en `docs/`, pero nadie se carga en la app offline. | Información inaccesible sin señal. | Persistir datos estáticos localmente, sincronizar al iniciar con conexión. | Alto |
| **Alto** | Mapbox offline | Sin configuración de tiles offline. El mapa requiere conexión constante. | `flutter_map` sin `TileStore`/`OfflineManager`. | En interiores o sin cobertura, el mapa no muestra nada. | Configurar `TileCache`, `TileStore` o distribuir tiles locales. | Medio |
| **Medio** | Credenciales | `config.env` contenía `SUPABASE_SECRET_KEY` además delanon key. | Archivo leído en `config.env`. | Exposición accidental si el archivo se filtra. | Quitar `SUPABASE_SECRET_KEY` del asset; usar solo `SUPABASE_URL` + `SUPABASE_ANON_KEY`. | Bajo |
| **Medio** | Arquitectura | Falta abstracción de repositorios (interfaces). Los repositorios son implementaciones concretas. | `catalogo_repository_impl.dart`, `busqueda_repository_impl.dart`. | Difícil cambio de proveedor de datos (ej. de Supabase a local). | Crear interfaces `abstract class` en `domain/` e inyectar implementaciones. | Medio |
| **Bajo** | Testing | Cobertura reducida (4 tests unitarios). | `test/` folder. | Riesgo de regressions no detectado. | Agregar tests de integración y widget tests para flujos críticos. | Bajo |
| **Bajo** | Performance | Sin optimizaciones de `const` widgets ni `ImageCache`. | Inspección visual. | Rendimiento podría degradarse en pantallas complejas. | Aplicar `const` donde sea posible, configurar `defaultTargetPlatform`. | Bajo |

---

## 13. Compatibilidad multiplataforma

| Característica | Android | iOS | Web |
|---|---|---|---|
| **Mapa base (Mapbox/flutter_map)** | Sí, via plataforma. Requiere token y configuración. | Sí, via plataforma. Requiere token y configuración. | **Sí**, pero con limitaciones de WebAuth/tile cross-origin. |
| **Variables de entorno (flutter_dotenv)** | Sí, asset embebido en IPA/APK. | Sí, igual. | **Cuidado**: Los assets pueden tener CORS issues en algunos casos. |
| **Supabase client** | Sí, SDK oficial Flutter. | Sí, SDK oficial Flutter. | Sí, pero depende de que las CORS permitan el dominio web. |
| **go_router** | Sí. | Sí. | Sí. |
| **Riverpod** | Sí. | Sí. | Sí. |
| **Almacenamiento local** | SQLite/SharedPreferences disponibles. | Available via plugins. | IndexedDB/dart:io disponible, pero el persistence API es distinto. |
| **Mapas offline** | No implementado. | No implementado. | No implementado. |
| **Deep links / app_links** | Configurado (package `app_links`). | Configurado (package `app_links`). | Configurado para web. |

**Brechas de compatibilidad:**
- No hay verificación de que el mismo código compile y funcione idénticamente en las tres plataformas.
- Web puede tener CORS restrictions con los endpoints de Supabase dependiendo de la configuración de la proyecto.

---

## 14. Propuesta de evolución sin reconstruir el proyecto

### Tecnologías a conservar

- **Flutter + Dart**: Base estable, multiplataforma comprobada.
- **go_router**: Enrutamiento declarativo funcional.
- **Riverpod**: Manejo de estado y DI a nivel de app.
- **flutter_map**: Capa de visualización sobre Mapbox (se puede mantener).
- **Supabase**: Backend actual; scripts SQL ya definidos.

### Tecnologías a optimizar / sustituir

- **flutter_dotenv + config.env**: Evaluar uso de `flutter_secure_storage` o variables de entorno build-time para evitar empaquetar credenciales en el cliente.
- **Mapbox Navigation SDK**: Considerar si la ruta peatonal requiere el SDK oficial o la solución de algoritmo propio + Mapbox Maps base.

### Componentes que necesitan refactorización

1. **Capa de datos offline**: Crear repositorio que intente leer localmente y caiga en línea si hay conexión.
2. **Motor de routing**: Implementación propia sobre la red `catalogo.navegacion` (nodos + aristas).
3. **Selección de origen/destino**: Pantallas unificadas que persistan la elección en Riverpod (no en memoria transitoria).
4. **Visualización de rutas**: Componente que dibuje polilíneas sobre `flutter_map` usando coordenadas calculadas.

### Funcionalidades faltantes

- Motor de rutas peatonales offline.
- Pantalla de selección de origen.
- Pantalla de selección de destino independiente.
- Indicaciones textuales "llegaste al edificio, el espacio está en la planta X".
- Sincronización de datos cuando recupera conexión.

### Propuesta específica para navegación peatonal offline

1. **Extraer la red de navegación** desde `catalogo.navegacion` (6 nodos, 30 aristas) y crear un archivo JSON/local Dart con la estructura:
   ```json
   { "nodes": [{id, lat, lng}, ...], "edges": [{source, target, distance}, ...] }
   ```
2. **Implementar Dijkstra o A*** en Dart puro sobre esos datos. No requiere dependencias nativas.
3. **Almacenar el JSON** en `assets/` de Flutter y cargarlo al inicio de la app (mismo mecanismo que `config.env`).
4. **Crear pantalla de routing**: Donde el usuario seleccione "Origen" (pin en mapa) y "Destino" (otro pin), y el motor calcule la ruta.
5. **Dibujar la ruta**: Usar la capa de `flutter_map` para mostrar una `Polyline` con las coordenadas calculadas.
6. **Flujo**:
   - App inicia → carga red de navegación local (si hay conexión, sincroniza con Supabase).
   - Usuario pulsa "Ruta" → elige origen/destino → motor calculita ruta → se dibuja sobre el mapa base Mapbox.
   - Si no hay conexión, usa la red local almacenada.

Esto permite:
- Funcionamiento offline completo para routing.
- Mantenimiento de Mapbox como visualización base.
- Reutilización del modelo de datos existente.
- Sin necesidad de reconstruir la app desde cero.

### Decisiones arquitectónicas previas a continuar

1. Definir si la red de navegación será **sola datos locales** o **sincronizada siempre** con Supabase.
2. Decidir si `config.env` con secrets se sigue usando o se migra a build-time vars.
3. Crear la abstracción de repositorio si se quiere cambiar proveedor de datos en futuro.
4. Priorizar la creación del modelo de routing antes que funcionalidades visuales adicionales.

---

## 15. Conclusiones técnicas

1. **Arquitectura válida pero incompleta**: El proyecto tiene una estructura feature-first decente con separación de responsabilidades, pero le faltan piezas críticas para el requerimiento principal (navegación peatonal offline).

2. **Offline es el mayor vacío**: La aplicación no está preparada para funcionar sin conexión. Los datos vienen totalmente de Supabase en línea, y no hay caché local ni motor de routing.

3. **Mapbox como esqueleto**: Mapbox (via `flutter_map`) provee la visualización del mapa base, pero toda la información espacial (edificios, nodos, rutas) viene de la base de datos propia. Esto es favorable: se puede mantener Mapbox y solo agregar datos locales.

4. **Camino factible sin reconstruir**: Es posible agregar navegación peatonal offline sin reescribir todo el proyecto. La estrategia de extraer la red de nodos/aristas, implementar routing en Dart y almacenar datos localmente es el enfoque de menor resistencia.

5. **Seguridad de credenciales**: El archivo `config.env` con `SUPABASE_SECRET_KEY` empaquetado en el app es un riesgo medio. Debe retirarse del asset y usar únicamente `SUPABASE_URL` + `SUPABASE_ANON_KEY` (que ya son públicos por diseño en Supabase).

6. **Testing reducido**: Solo 4 tests unitarios cubren DTOs y manejo de errores. Se recomienda expandir las pruebas antes de agregar funcionalidades críticas de routing.

7. **Proyección**: Si se implementa la estrategia de routing local + mapa Mapbox base, el proyecto cumplirá con el requerimiento de "funcionamiento offline" para las funcionalidades clave (visualizar mapa, listar edificios, buscar, y generar rutas peatonales dentro del campus sin internet).

---