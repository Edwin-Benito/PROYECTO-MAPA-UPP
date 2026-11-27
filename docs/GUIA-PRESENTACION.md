# Guía de presentación — Potro Mapa

Esta guía sirve para demostrar la aplicación en 5–7 minutos, explicar las
decisiones técnicas y responder las preguntas más probables.

## 1. Preparación (antes de la demo)

1. Emulador encendido y con internet:

   ```bash
   flutter emulators --launch micro_ai
   adb wait-for-device
   ```

2. Base de datos lista. En Supabase, ejecuta una vez:

   ```text
   docs/exponer-esquemas.sql
   docs/datos-ampliados.sql
   docs/datos-navegacion.sql
   docs/rpc-campus.sql
   ```

3. Comprueba los conteos con `docs/verificacion.sql`:

   ```text
   tipos 6 | edificios 4 | pisos 8 | espacios 27 | nodos 6 | aristas 30
   ```

4. Inicia la app:

   ```bash
   flutter run -d emulator-5554
   ```

5. Ten a mano el `README.md` y, si la red falla, una captura del mapa.

## 2. Guion de la demo (5–7 minutos)

### 2.1 Apertura (30 s)

> «Potro Mapa es una aplicación Flutter para localizar edificios y espacios de
> la UPP. Usa Supabase como backend y OpenStreetMap para el mapa. La paleta y
> los componentes siguen la identidad institucional.»

Muestra la pantalla del mapa.

### 2.2 Mapa (1.5 min)

1. Señala el **perímetro morado** del campus: se construyó con los vértices
   A–F del archivo `docs/UPP.kml`.
2. Toca el pin de **DOC‑1**. El mapa se centra y se abre el panel de niveles.
3. Muestra que DOC‑1 y BIB‑01 tienen **2 niveles**; DOC‑2 tiene **3**:
   Sótano, Planta Intermedia y Segundo Piso.
4. Usa los botones **+**, **−** y **mi ubicación** para recentrar el campus.
5. Desliza el carrusel inferior y selecciona **BIB‑01**.

Frase clave:

> «La estructura de pisos no es genérica: se migró a la estructura real del
> campus con un script idempotente.»

### 2.3 Búsqueda (1.5 min)

1. Pasa a la pestaña **Buscar**.
2. Escribe `aula`. Explica el **debounce de 350 ms**: la consulta se lanza
   cuando el usuario deja de escribir, no en cada tecla.
3. Activa el chip **Laboratorio**. Muestra que el texto y el filtro se combinan
   en una sola consulta.
4. Limpia con el botón **Limpiar** y prueba `cafetería`.
5. Abre un resultado.

Frase clave:

> «La categoría vive en `tipos_espacio`, no en `espacios`. El datasource
> resuelve primero los tipos de la categoría y luego filtra por `tipo_id`; por
> eso los chips y el texto no se pisan.»

### 2.4 Ficha de espacio (1.5 min)

1. Muestra el encabezado con icono, nombre, categoría, edificio, nivel y estado.
2. Revisa **Ubicación**, **Descripción** y **Cómo llegar**.
3. Pulsa **Ver en el mapa**.
4. Pulsa **Reportar información incorrecta** y envía un reporte de ejemplo.

Frase clave:

> «La ficha carga una sola vez por identificador y evita el bucle de recarga
> que ocurría al reconstruir la pantalla durante el estado de carga.»

### 2.5 Información y cierre (1 min)

1. Abre la pestaña **Info**: misión, cobertura del catálogo y enlaces.
2. Abre **Política de privacidad**.
3. Cierra con la arquitectura:

> «El proyecto está separado por features y capas: dominio, datos,
> presentación y ViewModel. Riverpod maneja el estado y go_router la navegación
> con tres ramas que conservan su estado.»

## 3. Puntos técnicos para mencionar

| Tema | Decisión |
|---|---|
| Backend | Supabase/PostgreSQL con tres esquemas: `catalogo`, `navegacion`, `plataforma`. |
| Seguridad | RLS de lectura pública solo para registros activos; la app usa la clave `anon`. |
| Mapas | `flutter_map` 8 + teselas de OpenStreetMap; sin costo de API. |
| Perímetro | Vértices A–F extraídos de `docs/UPP.kml`, cerrados para formar el polígono. |
| Estado | Riverpod 3 con `AsyncNotifier`; los resultados se protegen contra respuestas obsoletas con un contador de solicitud. |
| Navegación | `StatefulShellRoute.indexedStack` conserva el estado de Mapa, Buscar e Info. |
| Datos de prueba | 27 espacios, 8 pisos, 4 edificios y 30 aristas del perímetro. |
| Idempotencia | Todos los scripts de datos pueden ejecutarse varias veces sin duplicar. |

## 4. Preguntas frecuentes

**¿Por qué no Google Maps?**
`flutter_map` con OpenStreetMap evita depender de una clave de pago y permite
dibujar el perímetro y los pines con control total del estilo institucional.

**¿Cómo se calculan las rutas?**
El esquema `navegacion` ya tiene nodos y aristas del perímetro con distancia
haversine y tiempo peatonal. El cálculo paso a paso dentro de edificios queda
como siguiente iteración; la app actual ya muestra la ubicación y los niveles.

**¿Qué pasa si el usuario no tiene internet?**
Las pantallas muestran un mensaje en español y un botón de reintento. El mapa
necesita red para las teselas, pero la app no se cierra ni pierde el estado.

**¿Cómo se protegen los datos?**
La app solo lleva la clave `anon`. Las políticas RLS limitan la lectura a
registros activos y las escrituras a usuarios autenticados con rol admin/TI.
La contraseña de PostgreSQL y la clave `service_role` nunca se incluyen en la
app.

**¿Por qué hay funciones RPC si ya se exponen los esquemas?**
`docs/rpc-campus.sql` es un plan B: permite consultar el campus desde `public`
si en algún entorno no se pueden exponer esquemas personalizados. La app usa
las tablas directamente y las RPC quedan disponibles para integraciones.

**¿Qué se puede mejorar?**
- Cálculo de rutas paso a paso con el grafo completo.
- Planos por piso y resaltado del espacio sobre el plano.
- Autenticación y reportes persistidos en `plataforma`.
- Modo sin conexión con caché local.

## 5. Lista de verificación final

- [ ] La app abre en `emulator-5554`.
- [ ] El mapa muestra el perímetro y los 3 edificios.
- [ ] DOC‑1 y BIB‑01 muestran 2 niveles; DOC‑2 muestra 3.
- [ ] La búsqueda devuelve resultados al escribir y al filtrar.
- [ ] La ficha muestra categoría, estado y ubicación.
- [ ] «Ver en el mapa» regresa a la pestaña del mapa.
- [ ] Las pestañas Mapa, Buscar e Info conservan su estado.
- [ ] `flutter test` termina con todas las pruebas en verde.

## 6. Frase de cierre

> «Potro Mapa no es solo un mapa: es un catálogo navegable del campus con
> datos reales, búsqueda combinada y una base preparada para crecer hacia rutas
> peatonales y planos interactivos.»
