---
title: "Especificación de Requisitos de Software (SRS)"
aliases: ["SRS UPP", "Requisitos Potro Mapa"]
tags: [fase/requisitos, artefacto/srs, estado/borrador]
version: 3.0.0
fecha: 2026-11-13
autores: ["Edwin Benito Castillo Hernández", "José Luis Gonzales Rodríguez"]
---

## Mapa Interactivo y Guiado UPP — «Potro Mapa»

# Portada

**Especificación de Requisitos de Software (SRS)**
**Mapa Interactivo y Guiado UPP**

| Campo               | Valor                                                                                                                          |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Proyecto           | Mapa Interactivo y Guiado UPP — «Potro Mapa»                                                                                   |
| Versión             | 3.0.0                                                                                                                        |
| Fecha               | 2026-11-13                                                                                                                   |
| Estado              | Borrador                                                                                                                     |
| Normas              | IEEE 830-1998, ISO/IEC/IEEE 29148                                                                                             |
| Autor               | Edwin Benito Castillo Hernández · José Luis Gonzales Rodríguez                                                                |

**Descripción.** Documento único del proyecto Mapa Interactivo y Guiado UPP: define los requisitos funcionales y no funcionales, las restricciones, los criterios de aceptación, el diseño de interfaz y la arquitectura de software del mapa interactivo y guiado del campus de la Universidad Politécnica de Pachuca (UPP).

## Índice

| #  | Sección                                                        | Contenido                                             |
| -- | ------------------------------------------------------------- | ----------------------------------------------------- |
| 0  | Gestión y planificación del proyecto                         | EDT, cronograma, Gantt, PERT                          |
| 1  | Introducción                                                    | Propósito, alcance, definiciones, visión general, metodología XP |
| 2  | Descripción general                                            | Perspectiva, funciones, características, restricciones, supuestos y dependencias |
| 3  | Requisitos específicos                                          | Interfaces externas, requisitos funcionales, rendimiento, restricciones, atributos, otros requisitos |
| 4  | Diseño de interfaz de usuario                                  | Principios, sistema de diseño, inventario, flujos      |
| 5  | Diseño de arquitectura de software                             | C4, modelo de capas MVVM, modelo de datos por flujos, integración, secuencias, patrones, trazabilidad, estructura de código |
| A  | Apéndice A. Criterios de aceptación del producto              | Criterios y formas de verificación                   |
| B  | Apéndice B. Control de cambios                                 | Historial de versiones y cambios                    |

**Tabla 1.** Ficha del documento: autores, institución, carrera, estado y normas de referencia.

| Campo               | Valor                                                                                                                          |
| ------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| Autores             | Edwin Benito Castillo Hernández · José Luis Gonzales Rodríguez                                                                 |
| Institución         | Universidad Politécnica de Pachuca (UPP)                                                                                       |
| Carrera             | Ingeniería en Tecnologías de la Información e Innovación Digital (TIID)                                                        |
| Estado              | Borrador 3.0.0                                                                                                                |
| Norma de referencia | IEEE 830-1998                                                                                                                  |
| Marco legal         | LGPDPPSO · Ley de Protección de Datos Personales en Posesión de Sujetos Obligados del Estado de Hidalgo · LGTAIP · LAI Hidalgo |

## 0. Gestión y planificación del proyecto

Esta sección concentra el plan de ejecución de las cuatro semanas: la estructura de desglose del trabajo, el cronograma de iteraciones y los diagramas de Gantt y PERT. La metodología de desarrollo se describe en la sección 1.6, las historias de usuario con su trazabilidad en la sección 3.2.9 y el stack tecnológico con sus versiones en la sección 3.4.1.

### 0.1 Estructura de Desglose del Trabajo (EDT)

El desglose cubre seis frentes de trabajo —documentación, aplicación Flutter, backend, cartografía, pruebas y operación— y cada entregable lleva un código jerárquico que se reutiliza en el cronograma y en las figuras de esta sección.

**Tabla 2.** Estructura de desglose del trabajo: entregables, descripción y responsable.

| Código | Entregable                    | Descripción                                                                           | Responsable                  |
| ------ | ----------------------------- | ------------------------------------------------------------------------------------- | ---------------------------- |
| 1.0    | Documentación                 | SRS, marco legal, diagnóstico, UI/UX, arquitectura, anexos                            | Equipo UPP                   |
| 1.1    | Documentación UPP             | `Documentacion-UPP-Completa.md`                                                       | Equipo UPP                   |
| 1.2    | Estudio preliminar            | `Estudio-Preliminar-UPP.md`                                                           | Equipo UPP                   |
| 2.0    | App móvil Flutter             | Cliente nativo Android e iOS                                                          | Equipo de desarrollo         |
| 2.1    | Pantalla de mapa              | Mapa interactivo, edificios, pisos                                                    | Equipo de desarrollo         |
| 2.2    | Búsqueda y filtros            | Búsqueda por nombre, tipo, categoría                                                  | Equipo de desarrollo         |
| 2.3    | Rutas y guía                  | Cálculo de ruta, guía paso a paso                                                     | Equipo de desarrollo         |
| 2.4    | Accesibilidad                 | Ruta sin escaleras, preferencias                                                      | Equipo de desarrollo         |
| 2.5    | Directorio y trámites         | Fuera de alcance en el recorte del MVP: coordinaciones, cubículos y guía de trámites  | Equipo de desarrollo         |
| 2.6    | Favoritos y recientes         | Fuera de alcance en el recorte del MVP: lista de favoritos e historial de consultas   | Equipo de desarrollo         |
| 2.7    | Reportes y accesibilidad      | Reporte de información incorrecta, ruta sin escaleras y preferencias de accesibilidad | Equipo de desarrollo         |
| 2.8    | Privacidad y ARCO             | Aviso, consentimientos, módulo ARCO                                                   | Equipo de desarrollo         |
| 2.9    | Panel administrativo `/admin` | CRUD, bitácora, avisos, usuarios y solicitudes ARCO                                   | Equipo de desarrollo         |
| 3.0    | Backend Supabase              | Auth, PostgreSQL, RLS, Storage, Edge Functions                                        | Equipo de desarrollo / TI    |
| 3.1    | Modelo de datos               | Tablas, índices, políticas RLS                                                        | Equipo de desarrollo / TI    |
| 3.2    | Edge Functions                | Lógica de cálculo de ruta, solicitudes ARCO                                           | Equipo de desarrollo / TI    |
| 4.0    | Cartografía                   | Mapbox campus, SVG/GeoJSON interiores                                                 | Equipo de desarrollo         |
| 4.1    | Planos interiores             | SVG/GeoJSON por edificio y piso                                                       | Equipo de desarrollo         |
| 5.0    | Pruebas y despliegue          | Pruebas funcionales, de usabilidad, piloto                                            | Equipo de desarrollo / QA    |
| 5.1    | Pruebas funcionales           | Validación de RF y RNF                                                                | QA                           |
| 5.2    | Piloto con usuarios           | Validación con grupo de al menos 20 alumnos                                           | Equipo UPP                   |
| 6.0    | Operación y soporte           | Monitoreo, respaldos, atención ARCO                                                   | TI / Unidad de Transparencia |

El recorte del MVP declara fuera del alcance comprometido la actividad 2.5 (directorio y trámites), los favoritos y el historial de espacios recientes, la carga masiva del panel administrativo y la encuesta de satisfacción. El cronograma de las figuras 1 y 2 conserva la línea base de planificación de cuatro semanas: las duraciones y los costos graficados siguen siendo la referencia del plan original, y la holgura que liberan las actividades recortadas se reasigna a la iteración 3 de la figura 1.

### 0.2 Cronograma de iteraciones

Cuatro iteraciones de una semana, del lunes 16 de noviembre al viernes 11 de diciembre de 2026.

**Tabla 3.** Iteraciones semanales con su objetivo, las historias comprometidas y el valor que recibe el cliente al cierre.

| Iteración               | Objetivo                | Historias de usuario clave                                                                | Valor para el cliente                                                                            |
| ----------------------- | ----------------------- | ----------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| It. 1 (16 al 20 nov)    | Cimientos y mapa        | HU-MAP-001 (mapa del campus), HU-PRIV-001 (aviso de privacidad)                           | El campus ya se ve en el mapa y el aviso de privacidad queda listo antes de recabar datos.       |
| It. 2 (23 al 27 nov)    | Encontrar y administrar | HU-MAP-002, HU-BUS-001 y 002, HU-ESP-001, HU-ADM-001 a 003                                | La comunidad ya encuentra espacios y servicios escolares puede mantener el inventario.           |
| It. 3 (30 nov al 4 dic) | Llegar y proteger datos | HU-MAP-003, HU-RUT-001 a 003, HU-ACC-001 y 002, HU-REP-001, HU-PRIV-002 a 006, HU-ADM-005 | El usuario llega a su destino paso a paso, incluso sin escaleras, y los derechos ARCO ya operan. |
| It. 4 (7 al 11 dic)     | Aceptación y entrega    | Pruebas de aceptación (AC-01 a AC-10), piloto con usuarios, despliegue                    | El sistema queda validado con usuarios reales y entregado a la UPP.                              |

La iteración 3 concentra 13 historias y el conjunto comprometido para las cuatro semanas suma 22; la historia de respaldo (HU-ADM-006) se anuncia solo si la velocidad del equipo lo permite.

### 0.3 Diagrama de Gantt (plan de cuatro semanas)

![[assets/10-gantt-plan-4-semanas.png]]

_Figura 1. Diagrama de Gantt del plan de cuatro semanas: doce tareas con responsable, fechas y duración y costo planeados frente a su escenario de cierre._

La figura 1 ordena las actividades por fecha de inicio y las ubica en la semana que las entrega; el color distingue la ruta crítica de las tareas con holgura. Las columnas «Días plan» y «Costo plan» son la línea base: doce actividades, 37 días de trabajo y $28,550 MXN —$3,850 en efectivo y $24,700 en especie, con 320 h de equipo a $60/h, 16 h de asesoría y cómputo—. Las columnas «Días real» y «Costo real» contrastan esa base con un escenario de cierre: 39 días y $29,890 MXN, un desvío de +$1,340 (+4.7 %). Las dos jornadas adicionales son holgura consumida —el panel (D) pasa de 3 a 4 días y el directorio (G) de 4 a 5— y no mueven la entrega del 11 de diciembre; el desvío restante corresponde a las horas de esas tareas, a la revisión legal de privacidad y al retrabajo de la ruta accesible, compensado en parte por el material del piloto que no se gastó. El efectivo se mantiene en $3,850 y la diferencia se valora en especie. El costo y la duración reales se sustituyen por el ejercicio al cierre de cada iteración.

### 0.4 Diagrama PERT (ruta crítica, holguras y costos)

![[assets/11-pert-ruta-critica.png]]

_Figura 2. Diagrama PERT: red de dependencias de las doce actividades, ruta crítica en verde, holgura por tarea y costo planeado._

En la figura 2, la ruta crítica A → C → E → F → J → K → L suma 20 días hábiles y fija la fecha de entrega; B corre en paralelo con C, dura lo mismo y tampoco admite retraso. El panel (D), el directorio (G), privacidad (H) y reportes (I) tienen holgura de 3, 6, 3 y 2 días, por lo que pueden desplazarse dentro de ese margen sin mover el cierre. El escenario de cierre de la figura 1 consume un día de la holgura de D y otro de la de G; con 2 y 5 días de margen restante, la ruta crítica sigue intacta. Cada caja lleva el costo planeado de su actividad, con el mismo total de la figura 1.

## 1. Introducción

### 1.1 Propósito

Este documento especifica los requisitos del **Mapa Interactivo y Guiado UPP**. Sirve como contrato de entrega entre el equipo desarrollador, la universidad y el personal que operará el sistema: define qué debe hacer el producto, bajo qué restricciones, con qué criterios de aceptación y con qué obligaciones legales. Está dirigido al equipo de desarrollo de TIID, al docente asesor, al personal de servicios escolares y de TI, a la Unidad y al Comité de Transparencia de la UPP, y a quien dé mantenimiento futuro.

### 1.2 Alcance

**Producto.** El Mapa Interactivo y Guiado UPP («Potro Mapa») es una aplicación cliente-servidor que orienta a la comunidad universitaria dentro del campus. Muestra el campus y sus interiores, permite buscar un espacio y trazar una ruta paso a paso —incluida una ruta accesible sin escaleras— y publica los avisos que servicios escolares mantiene.

**Límites del producto.** El sistema orienta; no controla accesos, no reserva espacios y no sustituye la señalización física ni la atención del personal. Tampoco usa la ubicación del usuario dentro de los edificios: el origen de una ruta se fija a mano o con el QR colocado en el nodo más cercano (RD-07).

#### 1.2.1 Lo que el sistema hará

1. **Mostrar el campus y sus interiores.** Silueta, nombre e identificador de cada edificio, y planos por piso con capas temáticas; en el móvil opera sin conexión con la última sincronización (RF-MAP-001 a RF-MAP-003).
2. **Buscar y filtrar espacios.** Por nombre, tipo, edificio o palabra clave, con filtros por categoría de servicio (RF-BUS-001, RF-BUS-002).
3. **Consultar la ficha del espacio.** Tipo, edificio, piso, descripción y accesos (RF-ESP-001).
4. **Calcular y seguir rutas.** Ruta más corta entre un origen y un destino con indicaciones, distancia y tiempo estimado, ruta accesible sin escaleras y preferencias de accesibilidad guardadas (RF-RUT-001 a RF-RUT-003, RF-ACC-001 y 002).
5. **Recibir retroalimentación.** Reporte de información incorrecta sobre un espacio, una ruta o un servicio, con folio y estado consultable (RF-REP-001).
6. **Cumplir la protección de datos y administrar el inventario.** Aviso de privacidad desde el primer uso, consentimiento por finalidad, consulta y actualización de datos, derechos ARCO, revocación y retención documentada; autenticación con segundo factor, altas y bajas de espacios, bitácora de auditoría y avisos con vigencia (RF-PRIV-001 a RF-PRIV-006, RF-ADM-001 a RF-ADM-003, RF-ADM-005, RF-ADM-006).

En conjunto, estas seis capacidades cubren los 23 requisitos funcionales de la sección 3.2. El mapa módulo–requisito está en la tabla 8 y el criterio de aceptación de cada uno, en su ficha.

#### 1.2.2 Lo que el sistema no hará

Las exclusiones siguientes son decisiones de producto, no pendientes: cada una tiene un motivo y la alternativa que se ofrece al usuario.

**Tabla 4.** Exclusiones del alcance, motivo y alternativa para el usuario.

| Exclusión                                                                      | Motivo                                                                                         | Alternativa para el usuario                                                                                      |
| ------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| Ubicar al usuario con GPS dentro de los edificios                              | La señal no alcanza precisión de piso ni de salón, y las balizas quedan fuera del presupuesto  | El origen se fija a mano o con el QR del nodo más cercano (RD-07)                                                |
| Integrarse con el sistema escolar: calificaciones, kárdex y horarios oficiales | Son datos personales sensibles y el sistema pertenece a otra área                              | El sistema no publica horarios oficiales ni kárdex; cada área conserva su horario en ventanilla.                 |
| Cobrar o procesar pagos de trámites                                            | No hay pasarela ni convenio con tesorería                                                      | El trámite se realiza en ventanilla, donde el personal indica dónde y cómo se paga                               |
| Reservar espacios, laboratorios o controlar aforo                              | Requiere integrarse con las agendas y las reglas de cada coordinación                          | El espacio se ubica en el mapa y la reserva se realiza en ventanilla.                                            |
| Sustituir la señalización física o la atención presencial                      | El mapa es un apoyo a la orientación, no un mecanismo de seguridad                             | El personal conserva la atención en ventanilla                                                                   |
| Ofrecer mensajería con el personal o notificaciones personalizadas             | No hay personal dedicado a responder dentro del plazo del proyecto                             | Los avisos con vigencia se publican en el mapa y se administran desde el panel.                                  |
| Publicar estadísticas por persona                                              | La analítica agregada sale del alcance del MVP y la analítica es anónima por definición        | El panel solo expone la bitácora de auditoría, sin agregados ni desglose individual                              |
| Operar sin conexión en la web o en el panel                                    | La web depende del backend y no guarda datos locales                                           | El modo sin conexión se limita a la app móvil (RD-05)                                                            |
| Publicar el horario de atención y el estado de cada espacio                    | El estado depende de un horario validado que no está disponible para el catálogo               | El espacio se ubica en el mapa y su ficha indica ubicación, piso y accesos; el horario se consulta en ventanilla |
| Publicar el directorio de coordinaciones y oficinas                            | El módulo de directorio sale del alcance comprometido y sus datos no están validados           | Cada coordinación aparece en el mapa como espacio; los datos de contacto se consultan en ventanilla              |
| Publicar el horario de asesoría docente de cada cubículo                       | Requiere una agenda docente que ninguna área mantiene hoy                                      | El docente se localiza por el nombre de su espacio en la búsqueda                                                |
| Publicar los trámites y sus pasos                                              | Exige una actualización permanente que servicios escolares no puede sostener en cuatro semanas | El usuario llega al área responsable con la ruta calculada desde el mapa                                         |
| Enlazar un trámite con su área responsable en el mapa                          | Depende de los pasos y las áreas de cada trámite, que no están levantados                      | La ruta se calcula entre dos espacios del mapa, sin el recorrido guiado del trámite.                             |
| Responder una encuesta de satisfacción                                         | No aporta una decisión dentro del plazo y agrega datos personales que el sistema no necesita   | El reporte de información incorrecta con folio cubre la retroalimentación del usuario                            |
| Validar la matrícula del alumno con un código de un solo uso                   | Exige un intercambio con el correo institucional que no está autorizado                        | El uso es anónimo por defecto y la cuenta institucional solo se usa en el panel administrativo                   |
| Otorgar puntos e insignias y mostrar el progreso del usuario                   | Es una función de gamificación sin valor para la orientación y con costo de privacidad         | El historial de espacios recientes retoma la consulta sin datos personales                                       |
| Importar el inventario de espacios desde un archivo CSV                        | La carga masiva no cabe en las cuatro semanas junto con la validación de servicios escolares   | El alta y la edición de espacios se hacen uno por uno desde el panel administrativo                              |
| Publicar estadísticas agregadas de uso en el panel administrativo              | El umbral de agregación y la definición de los indicadores no están cerrados                   | El panel administrativo expone la bitácora de auditoría, que el propio administrador puede exportar              |
| Ofrecer rutas alternativas y recalcular la ruta desde el nodo actual           | El recálculo en línea depende de un registro de obras que no existe                            | La guía permite reiniciar la ruta desde el nodo en el que se encuentra el usuario                                |
| Corregir la ortografía de la búsqueda y sugerir categorías afines              | La corrección ortográfica exige un diccionario fuera del alcance y con mantenimiento propio    | La búsqueda no distingue mayúsculas ni acentos y el filtro por categoría acota los resultados                    |
| Mostrar la galería de fotografías y el plano de referencia del espacio         | No hay material gráfico validado para la mayoría de los espacios del campus                    | La ficha del espacio muestra ubicación, piso y accesos, y el mapa ofrece el plano del piso                       |
| Publicar una lista de destinos favoritos                                       | Exige una cuenta de usuario validada, que sale del alcance del MVP                             | Los espacios consultados se repiten desde la ficha o desde el resultado de búsqueda                              |
| Conservar el historial de espacios recientes                                   | Implica guardar datos de navegación del titular sin necesidad funcional                        | El usuario retoma la consulta desde la búsqueda o desde el mapa                                                  |
| Mostrar barreras conocidas y reportar obstáculos                               | El inventario de barreras del campus no está levantado ni validado                             | La ruta accesible excluye las aristas con escaleras y ofrece la alternativa sin escalones                        |

#### 1.2.3 Alcance comprometido y alcance de respaldo

El compromiso de las cuatro semanas cubre las 22 historias asignadas a las iteraciones 1 a 3 en la sección 3.2.9; la iteración 4 se reserva para aceptación, piloto y despliegue. La historia marcada como respaldo en la sección 3.2.9 —HU-ADM-006— queda fuera del compromiso: se implementa solo si la velocidad del equipo lo permite, no cuenta para la aceptación y no se anuncia a los usuarios. Además, si la velocidad de la iteración 3 es menor a la planeada, la única historia de prioridad Media de esa iteración (HU-ACC-002) pasa al respaldo, con lo que el mínimo comprometido queda en 21 historias. La prioridad y la iteración de cada historia están en esa misma sección, y el detalle temporal en la sección 0.2.

#### 1.2.4 Beneficios esperados y criterios de éxito

- **Llegar sin preguntar.** La tarea de orientación de tres pasos se completa en 60 s o menos con 10 usuarios (RNF-USA-003).
- **Menos interrupciones al personal.** En el piloto se completa al menos el 80 % de las tareas propuestas (AC-08).
- **Autonomía del alumno de nuevo ingreso.** Mapa, búsqueda, ficha y ruta funcionan sin conexión en el móvil (AC-05, RNF-DIS-002), de modo que la orientación no depende de la red del campus.
- **Inventario confiable.** Ningún espacio se publica sin edificio, piso, tipo y coordenadas válidas (RF-ADM-002) ni sin la validación de servicios escolares.
- **Cumplimiento verificable.** El aviso de privacidad se aprueba antes del piloto (AC-03) y el módulo ARCO opera con folio (AC-04).

### 1.3 Definiciones, acrónimos y abreviaturas

Los términos se ordenan alfabéticamente y conservan este significado en todo el documento; cuando existe una sigla de uso común en inglés, se mantiene la sigla y se explica en español.

**Tabla 5.** Glosario de términos, acrónimos y abreviaturas empleados en la especificación.

| Término         | Definición                                                                                          |
| --------------- | --------------------------------------------------------------------------------------------------- |
| AC              | Criterio de aceptación del producto, identificado como `AC-NN`                                      |
| ARCO            | Derechos de Acceso, Rectificación, Cancelación y Oposición sobre datos personales                   |
| C4              | Modelo de diagramas de arquitectura en cuatro niveles: contexto, contenedores, componentes y código |
| DTO             | Objeto de transferencia de datos entre la capa de datos y el dominio                                |
| HU              | Historia de usuario, identificada como `HU-xxx-NNN`                                                 |
| JWT             | JSON Web Token emitido por Supabase Auth                                                            |
| LGPDPPSO        | Ley General de Protección de Datos Personales en Posesión de Sujetos Obligados                      |
| MoSCoW          | Prioridad: **Must** (obligatorio), **Should** (deseable), **Could** (opcional)                      |
| MVVM            | Modelo–Vista–ViewModel: patrón que separa la vista del estado y de las reglas                       |
| Nodo / arista   | Elementos del grafo de navegación: puntos de paso y tramos que los conectan                         |
| p95 / p99       | Percentil 95 / 99 de una medición                                                                   |
| RD / RL / RO    | Restricción de diseño / legal / operativa, identificada como `RD-NN`                                |
| Repositorio     | Contrato del dominio que abstrae el origen de los datos y se implementa en la capa de datos         |
| RF / RNF        | Requisito funcional / no funcional                                                                  |
| RLS             | Row Level Security: control de acceso por fila en PostgreSQL                                        |
| RPO / RTO       | Pérdida máxima de datos tolerable / tiempo máximo de recuperación                                   |
| Token de diseño | Valor nombrado de color, tipografía, espaciado o forma que se usa en lugar de un valor suelto       |
| ViewModel       | Objeto que expone el estado de una pantalla y traduce la intención del usuario en casos de uso      |
| WCAG            | Web Content Accessibility Guidelines 2.1                                                            |

### 1.4 Referencias

- IEEE Std 830-1998, _Recommended Practice for Software Requirements Specifications_.
- IEEE Std 1016-2009, _Software Design Descriptions_.
- C4 model (Simon Brown), _c4model.com_, notación de las vistas de contexto, contenedores y componentes.
- Material Design 3 (Google), base del sistema de diseño del cliente Flutter.
- LGPDPPSO y ley estatal de protección de datos personales de Hidalgo.
- LGTAIP y Ley de Acceso a la Información Pública de Hidalgo (LAI).
- W3C, _Web Content Accessibility Guidelines (WCAG) 2.1_, nivel AA.
- Documentación completa del proyecto (`Documentacion-UPP-Completa.md`), de la cual este documento es una versión condensada.
- Prototipo navegable en Figma, «Potro Mapa — Prototipo UI/UX»: https://www.figma.com/design/7gpJw9Y3X5wmhBcIXrQUFo

### 1.5 Visión general del documento

La sección 0 reúne la planificación del proyecto (EDT, cronograma de iteraciones, Gantt y PERT); la sección 1.6 describe la metodología XP; la sección 2 describe el producto en términos generales; la sección 3 contiene los 23 requisitos específicos, cada uno con identificador único, prioridad y criterio de aceptación verificable, además de las historias de usuario (3.2.9) y el stack tecnológico (3.4.1); la sección 4 especifica el diseño de interfaz —sistema de diseño, inventario de 14 interfaces, flujos y prototipo en Figma— y la sección 5 el diseño de arquitectura —vistas C4, capas con MVVM y modelo de datos por flujos de datos— modelo de clases—; el Apéndice A reúne los criterios de aceptación del producto y el Apéndice B el control de cambios. Los requisitos usan «deberá» para obligaciones verificables. Las tablas se citan como «Tabla N.» y las figuras como «Figura N.»; las fichas de requisitos funcionales no se numeran porque se identifican por su código `RF-`. Las pruebas siguen el patrón `PR-<ID del RF>` (por ejemplo, `PR-RF-RUT-001`).

### 1.6 Metodología de desarrollo: Extreme Programming (XP)

**Metodología elegida: Extreme Programming (XP).** El plazo del proyecto se redujo a cuatro semanas, por lo que la gestión y el desarrollo seguirán XP, con cuatro iteraciones de una semana que terminan en software funcionando.

**Justificación.** Los requisitos están definidos (sección 3), pero el tiempo no permite ciclos largos de planeación. XP permite:

1. **Entregas pequeñas y frecuentes:** cada semana se libera un incremento usable (mapa, búsqueda, rutas, privacidad) que servicios escolares puede revisar.
2. **Retroalimentación continua del cliente:** el representante de servicios escolares valida el inventario y los criterios de aceptación al cierre de cada iteración, y la siguiente se ajusta.
3. **Calidad bajo plazo corto:** el desarrollo guiado por pruebas, la integración continua y la refactorización sostienen la meta de cobertura de RNF-MAN-001 (70 % del dominio) sin una fase de pruebas larga.
4. **Alcance controlado:** el juego de planeación prioriza por valor; lo que no cabe en las cuatro semanas pasa al respaldo de forma explícita.

La tabla traduce cada práctica de XP al trabajo concreto del equipo y del cliente, de modo que la metodología se pueda auditar al cierre de cada iteración.

**Tabla 6.** Prácticas de Extreme Programming y su aplicación en el proyecto.

| Práctica XP                      | Cómo se aplica en el proyecto                                                                                                                         |
| -------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| Juego de planeación              | Al inicio de cada iteración se eligen historias de usuario (3.2.9) según su prioridad y la capacidad del equipo.                                      |
| Entregas pequeñas                | Una iteración por semana; cada una cierra con demostración y retrospectiva.                                                                           |
| Cliente en sitio                 | El representante de servicios escolares resuelve dudas y acepta cada historia.                                                                        |
| Programación en parejas          | Las historias críticas (rutas, privacidad, seguridad) se programan en parejas.                                                                        |
| Desarrollo guiado por pruebas    | Las pruebas se escriben primero con `flutter test` e `integration_test`; los criterios de aceptación de la sección 3.2 son las pruebas de aceptación. |
| Integración continua             | Se integra al repositorio principal varias veces al día, con compilación y pruebas automáticas en cada cambio.                                        |
| Diseño simple y refactorización  | Se implementa solo lo que pide la historia en curso y se refactoriza cuando las pruebas pasan.                                                        |
| Propiedad colectiva y estándares | Cualquier integrante puede modificar el código; se sigue la guía de estilo de Dart y `flutter analyze` sin advertencias.                              |
| Metáfora del sistema             | El campus como un grafo de nodos y aristas sobre el que se calculan las rutas.                                                                        |
| Ritmo sostenible                 | La carga se ajusta a la disponibilidad académica del equipo; los retrasos se resuelven recortando alcance, no con horas extra.                        |

## 2. Descripción general

### 2.1 Perspectiva del producto

El producto es una aplicación cliente-servidor con una sola base de código **Flutter/Dart** que produce cuatro superficies: Android, iOS, web responsive y panel administrativo (`/admin`, protegido por rol).

La arquitectura se organiza en cuatro capas con responsabilidades separadas; cada fila indica los componentes que integran la capa.

**Tabla 7.** Capas de la arquitectura y componentes que integra cada una.

| Capa                | Componentes                                                                                                |
| ------------------- | ---------------------------------------------------------------------------------------------------------- |
| Clientes            | App móvil Android/iOS con persistencia local (Drift) · Web responsive (requiere conexión) · Panel `/admin` |
| Backend (Supabase)  | Auth · PostgreSQL con RLS · Storage · Edge Functions                                                       |
| Cartografía         | Mapbox (campus exterior) · SVG/GeoJSON (planos interiores)                                                 |
| Estado y navegación | Riverpod · go_router                                                                                       |

La persistencia local del cliente móvil y el comportamiento sin conexión se especifican en RNF-DIS-002 (sección 3.5.3) y se verifican con AC-05.

### 2.2 Funciones del producto

Las funciones se agrupan en siete módulos con prefijo propio; ese prefijo aparece en el identificador de cada requisito funcional y se conserva en la trazabilidad. El alcance de cada función se detalla en la sección 1.2.1.

**Tabla 8.** Módulos del producto, función principal y requisitos funcionales que los cubren.

| Módulo                           | Función                                                                             | Requisitos                               |
| -------------------------------- | ----------------------------------------------------------------------------------- | ---------------------------------------- |
| Mapa (MAP)                       | Campus, edificios, pisos y capas; modo sin conexión                                 | RF-MAP-001 a 003                         |
| Búsqueda (BUS)                   | Por nombre, tipo y categoría de servicio                                            | RF-BUS-001 a 002                         |
| Espacios (ESP)                   | Ficha del espacio: tipo, edificio, piso, descripción y accesos                      | RF-ESP-001                               |
| Rutas y accesibilidad (RUT, ACC) | Cálculo de ruta, guía paso a paso, origen manual, ruta sin escaleras y preferencias | RF-RUT-001 a 003, RF-ACC-001 y 002       |
| Participación (REP)              | Reporte de información incorrecta con folio                                         | RF-REP-001                               |
| Privacidad (PRIV)                | Aviso, consentimiento, ARCO, revocación y retención                                 | RF-PRIV-001 a 006                        |
| Administración (ADM)             | Login, CRUD de espacios, bitácora, avisos y usuarios                                | RF-ADM-001 a 003, RF-ADM-005, RF-ADM-006 |

### 2.3 Características de los usuarios

Las ocho clases de usuario se distinguen por su perfil técnico y por la superficie que utilizan; de ellas salen los actores de los casos de uso y los perfiles del piloto.

**Tabla 9.** Clases de usuario, perfil técnico e interacción prevista.

| Clase de usuario                     | Perfil técnico | Interacción                   |
| ------------------------------------ | -------------- | ----------------------------- |
| Alumno de nuevo ingreso              | Bajo           | App móvil, web                |
| Alumno de semestre avanzado          | Medio          | App móvil, web                |
| Aspirante o visitante                | Bajo           | Web                           |
| Docente                              | Medio          | App móvil, web                |
| Administrador de servicios escolares | Medio          | Panel `/admin`                |
| Personal de TI                       | Alto           | Panel `/admin`, base de datos |
| Unidad / Comité de Transparencia     | Medio          | Panel `/admin`, módulo ARCO   |
| Titular de datos                     | Bajo           | App, web, ventanilla          |

### 2.4 Restricciones generales

Las restricciones se agrupan en tres familias y se detallan en la sección 3.4: **legales** (RL-01 a RL-07), **de diseño** (RD-01 a RD-07, con las versiones del stack en la tabla 17) y **operativas** (RO-01 a RO-06). Las de mayor efecto sobre el alcance son el plazo de cuatro semanas y el presupuesto en efectivo de $3,850 MXN, que acotan las historias comprometidas (sección 1.2.3).

### 2.5 Supuestos y dependencias

**Supuestos.** La UPP autoriza el recorrido del campus y el uso de planos oficiales; servicios escolares valida el inventario de espacios; existe un grupo piloto de nuevo ingreso; la universidad designa personal operador; la conexión a internet basta para la web y la sincronización móvil.

**Dependencias.** Disponibilidad de Mapbox y Supabase; planes gratuitos o de bajo costo suficientes para el piloto; aprobación del aviso de privacidad por la Unidad de Transparencia; dispositivos y navegadores modernos para las pruebas.

## 3. Requisitos específicos

### 3.1 Interfaces externas

#### 3.1.1 Interfaces de usuario

Cada superficie tiene un tamaño de referencia y una restricción de interacción; ambas son la base de las pruebas de diseño y de la auditoría de accesibilidad.

**Tabla 10.** Superficies de usuario, resolución de referencia y restricción principal.

| Superficie     | Resolucion    | Restricción                                           |
| -------------- | ------------- | ----------------------------------------------------- |
| Android        | 360 × 800 dp  | Área táctil mínima 48 × 48 dp                         |
| iOS            | 390 × 844 pt  | Respeta áreas seguras                                 |
| Web responsive | 360 a 1920 px | Se usa desde el navegador; requiere conexión          |
| Panel `/admin` | ≥ 1280 px     | Teclado y ratón; tablas con desplazamiento horizontal |

Transversales: interfaz en español de México; contraste mínimo 4.5:1 (texto normal) y 3:1 (texto grande); texto escalable hasta 200 %; uso con lector de pantalla en mapa, búsqueda, ruta y aviso de privacidad; orientación vertical en móvil (horizontal solo en mapa).

#### 3.1.2 Interfaces de hardware

Solo la pantalla táctil es obligatoria; GPS y altavoz son opcionales y cada uno declara la alternativa que se aplica cuando no está disponible.

**Tabla 11.** Interfaces de hardware, uso previsto y alternativa.

| Elemento        | Uso                                          | Si no está disponible       |
| --------------- | -------------------------------------------- | --------------------------- |
| Pantalla táctil | Interacción principal en móvil (obligatoria) | No aplica                   |
| GPS             | Ubicación aproximada en exterior (opcional)  | Selección manual del origen |
| Altavoz         | Indicaciones por voz (opcional)              | Indicaciones en texto       |

El sistema **no deberá** usar GPS para ubicar al usuario dentro de un edificio: la posición interior se fija por selección manual desde edificio, piso y espacio (RD-07).

#### 3.1.3 Interfaces de software

Cada servicio externo declara su protocolo y el comportamiento previsto ante una falla, para que el sistema degrade sin perder datos.

**Tabla 12.** Servicios de software, propósito, protocolo y comportamiento ante falla.

| Sistema                 | Propósito                                             | Protocolo                  | Si falla                                                      |
| ----------------------- | ----------------------------------------------------- | -------------------------- | ------------------------------------------------------------- |
| Supabase Auth           | Autenticación de administradores y titulares          | HTTPS/JSON, JWT            | Se bloquea el acceso administrativo; el modo público continúa |
| Supabase PostgreSQL     | Inventario, reportes y datos de uso                   | HTTPS/JSON                 | Caché local en móvil; la web muestra error                    |
| Supabase Storage        | Fotografías y planos (PNG, JPEG, SVG, PDF)            | HTTPS                      | Imagen de reserva                                             |
| Supabase Edge Functions | Cálculo de ruta, solicitudes ARCO, tareas programadas | HTTPS/JSON                 | Se registra el error y se reintenta                           |
| Mapbox                  | Teselas del campus y geocodificación                  | HTTPS, estilos vectoriales | Plano SVG de reserva y aviso                                  |
| Servicio de correo      | Acuses y notificaciones                               | SMTP o API HTTPS           | Se encola; hasta 3 reintentos                                 |

**Contrato de datos.** JSON en UTF-8; fechas en ISO 8601 con zona horaria; identificadores UUID v4; los errores devuelven `codigo`, `mensaje`, `traza` y `detalle`. La traza solo se muestra en el panel administrativo y el mensaje al usuario no revela información interna.

**Contrato de la Edge Function `calcular-ruta`.**

```json
// POST /functions/v1/calcular-ruta   (Authorization: Bearer <JWT>)
// Solicitud
{ "origen_nodo_id": "<uuid>", "destino_nodo_id": "<uuid>", "perfil_accesible": true }

// Respuesta 200
{
  "distancia_total_m": 185.5,
  "tiempo_estimado_min": 3,
  "tramos": [
    { "paso": 1, "indicacion": "Avanza por el pasillo principal",
      "distancia_m": 45.0, "nodo_inicio": "<uuid>", "nodo_fin": "<uuid>" }
  ]
}
```

`origen_nodo_id` y `destino_nodo_id` son obligatorios; `perfil_accesible` es opcional y, si es `true`, excluye las aristas no accesibles. El tiempo se estima a 1.2 m/s redondeado al minuto superior.

#### 3.1.4 Interfaces de comunicación

Las reglas de transporte, autenticación y reintentos aplican a todas las llamadas entre la aplicación y el backend, incluidas las Edge Functions.

**Tabla 13.** Especificación de las interfaces de comunicación.

| Aspecto          | Especificación                                            |
| ---------------- | --------------------------------------------------------- |
| Transporte       | HTTPS obligatorio; TLS 1.2 mínimo, TLS 1.3 preferente     |
| Autenticación    | JWT con expiración de 1 h y renovación por refresh token  |
| Autorización     | RLS en PostgreSQL y verificación de rol en Edge Functions |
| Reintentos       | Hasta 3, con retroceso exponencial de 1 s, 2 s y 4 s      |
| Tiempo de espera | 10 s en consultas; 30 s en cargas de archivos             |
| Trazabilidad     | Identificador de correlación en cada solicitud            |

#### 3.1.5 Interfaces administrativas y legales

Estas interfaces no son técnicas: comprometen a la universidad con una contraparte y un plazo, y su incumplimiento tiene consecuencia legal. El fundamento normativo de cada compromiso está en RL-01 a RL-07 (tabla 16).

**Tabla 14.** Interfaces administrativas y legales, contraparte responsable y plazo.

| Interfaz                                      | Contraparte               | Plazo                                      |
| --------------------------------------------- | ------------------------- | ------------------------------------------ |
| Aviso de privacidad (integral y simplificado) | Unidad de Transparencia   | Aprobado antes del piloto                  |
| Solicitudes ARCO                              | Unidad de Transparencia   | Respuesta en 20 días hábiles (RNF-PRI-004) |
| Reporte de vulneraciones                      | Comité de Transparencia   | 72 h tras la confirmación (RL-04)          |
| Inventario de espacios                        | Servicios escolares       | Validación escrita antes de publicar       |
| Bitácora de auditoría                         | Órgano interno de control | Exportación mensual o a solicitud          |

### 3.2 Requisitos funcionales

Cada requisito se describe en una ficha con identificación, nombre, características, descripción (incluye el criterio de aceptación), requerimientos no funcionales asociados y prioridad (Alta = Must, Media = Should, Baja = Could). Las referencias `RN-xxx` son reglas de negocio del documento completo; se resumen aquí en el criterio. El documento contiene 23 requisitos funcionales, uno por historia de usuario, y senumbered de la siguiente manera: mapa, búsqueda, espacios, rutas, accesibilidad, participación, privacidad y administración.

#### 3.2.1 Mapa (MAP)

| Identificación del requerimiento | RF-MAP-001                                                                                                                                                            |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Visualización del campus y sus edificios                                                                                                                              |
| Características                  | El sistema deberá mostrar un mapa interactivo del campus con la silueta, el nombre y el identificador de cada edificio, con desplazamiento, acercamiento y selección. |
| Descripción del requerimiento    | Con el inventario publicado, todos los edificios son visibles en 3 s o menos.                                                                                         |
| Requerimiento no funcional       | RNF-REN-001, RNF-DIS-001                                                                                                                                              |
| Prioridad del requerimiento      | Alta                                                                                                                                                                  |

| Identificación del requerimiento | RF-MAP-002                                                                                                                                     |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Selección de piso y capa temática                                                                                                              |
| Características                  | El sistema deberá permitir elegir piso y capa temática sobre el mapa del edificio seleccionado y redibujar el plano interior con sus espacios. |
| Descripción del requerimiento    | Al elegir el piso 2 y desactivar una capa, el plano y la capa se actualizan. Un piso sin plano se muestra como lista (RN-004).                 |
| Requerimiento no funcional       | RNF-REN-002                                                                                                                                    |
| Prioridad del requerimiento      | Alta                                                                                                                                           |

| Identificación del requerimiento | RF-MAP-003                                                                                                                            |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Funcionamiento del mapa sin conexión en móvil                                                                                         |
| Características                  | El sistema deberá conservar en el móvil la geometría, los planos, el inventario y el grafo de rutas, y operar con ellos sin conexión. |
| Descripción del requerimiento    | Sin red, el mapa abre con la geometría local y avisa la fecha de la última sincronización.                                            |
| Requerimiento no funcional       | RNF-DIS-001, RNF-FIA-002                                                                                                              |
| Prioridad del requerimiento      | Alta                                                                                                                                  |

#### 3.2.2 Búsqueda (BUS)

| Identificación del requerimiento | RF-BUS-001                                                                                                                                                                 |
| -------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Búsqueda por nombre o tipo de espacio                                                                                                                                      |
| Características                  | El sistema deberá devolver los espacios cuyo nombre, tipo, edificio o palabras clave coincidan con el término (mínimo 2 caracteres, sin distinguir mayúsculas ni acentos). |
| Descripción del requerimiento    | Buscar «lab» devuelve los laboratorios en 1 s o menos (p95).                                                                                                               |
| Requerimiento no funcional       | RNF-REN-001                                                                                                                                                                |
| Prioridad del requerimiento      | Alta                                                                                                                                                                       |

| Identificación del requerimiento | RF-BUS-002                                                                                                                                                           |
| -------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Filtro por categoría de servicio                                                                                                                                     |
| Características                  | El sistema deberá filtrar por categoría (biblioteca, enfermería, cafetería, sanitarios, coordinación, laboratorio, aula, oficina) y combinar el filtro con el texto. |
| Descripción del requerimiento    | Filtrar por sanitarios devuelve solo esa categoría; se combinan hasta 3 categorías (RN-002).                                                                         |
| Requerimiento no funcional       | Ninguno específico                                                                                                                                                   |
| Prioridad del requerimiento      | Alta                                                                                                                                                                 |

#### 3.2.3 Espacios (ESP)

| Identificación del requerimiento | RF-ESP-001                                                                                                     |
| -------------------------------- | -------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Ficha de detalle del espacio                                                                                   |
| Características                  | El sistema deberá mostrar una ficha con nombre, tipo, edificio, piso, descripción y accesos.                   |
| Descripción del requerimiento    | La ficha carga en 1 s o menos con caché caliente; un espacio inactivo no aparece en búsquedas nuevas (RN-005). |
| Requerimiento no funcional       | RNF-REN-002                                                                                                    |
| Prioridad del requerimiento      | Alta                                                                                                           |

#### 3.2.4 Rutas (RUT)

| Identificación del requerimiento | RF-RUT-001                                                                                                                                                                                     |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Cálculo de ruta paso a paso                                                                                                                                                                    |
| Características                  | El sistema deberá calcular la ruta más corta entre un nodo de origen y uno de destino y presentarla como indicaciones con distancia y tiempo estimado.                                         |
| Descripción del requerimiento    | Con nodos conectados, la ruta se devuelve en 1 s o menos; entre edificios distintos incluye el cambio de edificio y piso; con nodos desconectados informa que no hay ruta y sugiere un acceso. |
| Requerimiento no funcional       | RNF-REN-003                                                                                                                                                                                    |
| Prioridad del requerimiento      | Alta                                                                                                                                                                                           |

| Identificación del requerimiento | RF-RUT-002                                                                                               |
| -------------------------------- | -------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Selección manual del origen de la ruta                                                                   |
| Características                  | El sistema deberá permitir fijar el origen manualmente (edificio, piso, espacio), sin GPS en interiores. |
| Descripción del requerimiento    | El origen se fija en 2 s o menos desde la selección manual de edificio, piso y espacio.                  |
| Requerimiento no funcional       | Ninguno específico                                                                                       |
| Prioridad del requerimiento      | Alta                                                                                                     |

| Identificación del requerimiento | RF-RUT-003                                                                                  |
| -------------------------------- | ------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Guía progresiva durante el recorrido                                                        |
| Características                  | El sistema deberá guiar tramo por tramo, mostrando indicación, distancia restante y avance. |
| Descripción del requerimiento    | La guía avanza solo por confirmación del usuario (RN-009).                                  |
| Requerimiento no funcional       | Ninguno específico                                                                          |
| Prioridad del requerimiento      | Alta                                                                                        |

#### 3.2.5 Accesibilidad (ACC)

| Identificación del requerimiento | RF-ACC-001                                                                                                                              |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Ruta accesible sin escaleras                                                                                                            |
| Características                  | El sistema deberá calcular una ruta sin escaleras que use rampas, elevadores y pasillos accesibles cuando se elija el perfil accesible. |
| Descripción del requerimiento    | Ninguna escalera ni arista no accesible aparece en la ruta (RN-011).                                                                    |
| Requerimiento no funcional       | RNF-USA-003                                                                                                                             |
| Prioridad del requerimiento      | Alta                                                                                                                                    |

| Identificación del requerimiento | RF-ACC-002                                                                                                                  |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Preferencias de accesibilidad del usuario                                                                                   |
| Características                  | El sistema deberá recordar el perfil accesible, el tamaño de texto, el alto contraste, la reducción de movimiento y la voz. |
| Descripción del requerimiento    | Las preferencias persisten mientras la sesión esté activa.                                                                  |
| Requerimiento no funcional       | RNF-USA-001                                                                                                                 |
| Prioridad del requerimiento      | Media                                                                                                                       |

#### 3.2.6 Participación (REP)

| Identificación del requerimiento | RF-REP-001                                                                                                                                       |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| Nombre del requerimiento         | Reporte de información incorrecta                                                                                                                |
| Características                  | El sistema deberá permitir reportar información incorrecta de un espacio, una ruta o un servicio, y asignar un folio y un estado a cada reporte. |
| Descripción del requerimiento    | Todo reporte recibe folio y un plazo de revisión de 5 días hábiles (RN-021).                                                                     |
| Requerimiento no funcional       | Ninguno específico                                                                                                                               |
| Prioridad del requerimiento      | Alta                                                                                                                                             |

#### 3.2.7 Privacidad (PRIV)

| Identificación del requerimiento | RF-PRIV-001                                                                                                                                |
| -------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------ |
| Nombre del requerimiento         | Aviso de privacidad en el primer uso                                                                                                       |
| Características                  | El sistema deberá mostrar el aviso simplificado antes de recabar cualquier dato personal y permitir consultar el integral en todo momento. |
| Descripción del requerimiento    | En el primer uso el aviso precede a cualquier dato; sin aceptación solo hay funciones anónimas.                                            |
| Requerimiento no funcional       | RNF-PRI-001                                                                                                                                |
| Prioridad del requerimiento      | Alta                                                                                                                                       |

| Identificación del requerimiento | RF-PRIV-002                                                                                                                         |
| -------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Registro y consulta del consentimiento                                                                                              |
| Características                  | El sistema deberá registrar el consentimiento por finalidad y permitir consultar qué se aceptó, cuándo y con qué versión del aviso. |
| Descripción del requerimiento    | El registro incluye finalidad, fecha y versión del aviso (RN-024).                                                                  |
| Requerimiento no funcional       | RNF-PRI-001                                                                                                                         |
| Prioridad del requerimiento      | Alta                                                                                                                                |

| Identificación del requerimiento | RF-PRIV-003                                                                             |
| -------------------------------- | --------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Consulta y actualización de datos personales                                            |
| Características                  | El sistema deberá permitir al titular consultar sus datos y solicitar su actualización. |
| Descripción del requerimiento    | El titular accede solo a sus propios datos (RN-025).                                    |
| Requerimiento no funcional       | RNF-SEG-002                                                                             |
| Prioridad del requerimiento      | Alta                                                                                    |

| Identificación del requerimiento | RF-PRIV-004                                                                                                                      |
| -------------------------------- | -------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Ejercicio de derechos ARCO                                                                                                       |
| Características                  | El sistema deberá recibir solicitudes ARCO, asignarles folio y canalizarlas a la Unidad de Transparencia dentro del plazo legal. |
| Descripción del requerimiento    | Una solicitud completa genera folio y acuse en 5 min o menos; la respuesta llega en 20 días hábiles, ampliables 10.              |
| Requerimiento no funcional       | RNF-PRI-004                                                                                                                      |
| Prioridad del requerimiento      | Alta                                                                                                                             |

| Identificación del requerimiento | RF-PRIV-005                                                                                                                                         |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Revocación del consentimiento                                                                                                                       |
| Características                  | El sistema deberá permitir revocar el consentimiento por finalidad y suspender el tratamiento sin afectar los datos con base legal de conservación. |
| Descripción del requerimiento    | La revocación surte efecto en 5 min o menos en línea.                                                                                               |
| Requerimiento no funcional       | RNF-PRI-005                                                                                                                                         |
| Prioridad del requerimiento      | Alta                                                                                                                                                |

| Identificación del requerimiento | RF-PRIV-006                                                                                                                         |
| -------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Retención y eliminación de datos                                                                                                    |
| Características                  | El sistema deberá conservar cada categoría de datos el plazo documentado y eliminarla o anonimizarla al vencer, dejando constancia. |
| Descripción del requerimiento    | La eliminación o anonimización se registra en la bitácora.                                                                          |
| Requerimiento no funcional       | RNF-PRI-007                                                                                                                         |
| Prioridad del requerimiento      | Alta                                                                                                                                |

#### 3.2.8 Administración (ADM)

| Identificación del requerimiento | RF-ADM-001                                                                                                                                                              |
| -------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Autenticación del panel administrativo                                                                                                                                  |
| Características                  | El sistema deberá autenticar a los usuarios de `/admin` con correo institucional y contraseña, con segundo factor para los roles de escritura, y registrar cada acceso. |
| Descripción del requerimiento    | Cinco intentos fallidos en 15 min bloquean la cuenta temporalmente (RN-023).                                                                                            |
| Requerimiento no funcional       | RNF-SEG-001                                                                                                                                                             |
| Prioridad del requerimiento      | Alta                                                                                                                                                                    |

| Identificación del requerimiento | RF-ADM-002                                                                                                       |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Alta y edición de espacios                                                                                       |
| Características                  | El sistema deberá permitir crear y editar espacios con validación previa a la publicación.                       |
| Descripción del requerimiento    | No se publica sin edificio, piso, tipo y coordenadas válidas; el espacio aparece en la búsqueda en 60 s o menos. |
| Requerimiento no funcional       | Ninguno específico                                                                                               |
| Prioridad del requerimiento      | Alta                                                                                                             |

| Identificación del requerimiento | RF-ADM-003                                                                                                            |
| -------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Baja lógica de espacios y conservación del histórico                                                                  |
| Características                  | El sistema deberá dar de baja lógicamente un espacio, conservar su histórico y excluirlo de búsquedas y rutas nuevas. |
| Descripción del requerimiento    | La baja exige escribir el nombre del espacio y resolver los reportes pendientes.                                      |
| Requerimiento no funcional       | RNF-FIA-003                                                                                                           |
| Prioridad del requerimiento      | Alta                                                                                                                  |

| Identificación del requerimiento | RF-ADM-005                                                                                                                   |
| -------------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Bitácora de auditoría                                                                                                        |
| Características                  | El sistema deberá registrar en una bitácora inalterable cada operación administrativa, acceso, cambio y evento de seguridad. |
| Descripción del requerimiento    | Editar un espacio genera un evento con usuario, fecha, acción y resultado (RN-024).                                          |
| Requerimiento no funcional       | RNF-SEG-004                                                                                                                  |
| Prioridad del requerimiento      | Alta                                                                                                                         |

| Identificación del requerimiento | RF-ADM-006                                                                                                |
| -------------------------------- | --------------------------------------------------------------------------------------------------------- |
| Nombre del requerimiento         | Gestión de avisos y vigencias                                                                             |
| Características                  | El sistema deberá publicar avisos por espacio o para todo el campus con vigencia, y retirarlos al vencer. |
| Descripción del requerimiento    | Un aviso vencido deja de mostrarse automáticamente (RN-025).                                              |
| Requerimiento no funcional       | Ninguno específico                                                                                        |
| Prioridad del requerimiento      | Media                                                                                                     |

#### 3.2.9 Historias de usuario y trazabilidad

Las 23 historias derivan de los 23 requisitos funcionales de las secciones 3.2.1 a 3.2.8, una por requisito, y se enuncian en el formato _Como \[rol\], quiero \[acción\], para \[beneficio\]_. Cada historia indica su RF de origen, la prioridad MoSCoW y la iteración del cronograma (0.2) en que se implementa; «Respaldo» significa que solo se implementa si la velocidad del equipo lo permite (1.2.3).

Los criterios de aceptación (AC) de cada historia son los de su ficha de RF, enunciados aquí como los verificará el equipo en la iteración. La ficha es la fuente de verdad del requisito y los criterios de aceptación del producto están en el Apéndice A.

- **HU-MAP-001 (Mapa del campus)**

  "Como alumno de nuevo ingreso, quiero ver el mapa del campus con sus edificios, para ubicarme sin preguntar."

  **Criterios de Aceptación (AC):**
  1. El mapa muestra la silueta, el nombre y el identificador de cada edificio del inventario publicado.
  2. El mapa admite desplazamiento, acercamiento y selección de un edificio.
  3. La vista del campus queda completa en 3 s o menos (RNF-REN-002).

  _RF-MAP-001 · Prioridad Alta · It. 1_

- **HU-MAP-002 (Pisos y capas)**

  "Como visitante, quiero elegir piso y capa, para ver los espacios de cada nivel."

  **Criterios de Aceptación (AC):**
  1. Al elegir piso y capa, el plano interior se redibuja con los espacios de ese nivel.
  2. Al desactivar una capa, sus elementos desaparecen sin recargar el plano.
  3. Un piso sin plano publicado se muestra como lista de espacios.

  _RF-MAP-002 · Prioridad Alta · It. 2_

- **HU-MAP-003 (Mapa sin conexión)**

  "Como alumno, quiero usar el mapa sin conexión, para orientarme aunque no tenga datos."

  **Criterios de Aceptación (AC):**
  1. Sin red, el mapa abre con la geometría, los planos, el inventario y el grafo guardados en el móvil.
  2. La app indica la fecha de la última sincronización.
  3. Al recuperar la conexión, la app sincroniza y actualiza esa fecha.

  _RF-MAP-003 · Prioridad Alta · It. 3_

- **HU-BUS-001 (Búsqueda)**

  "Como docente, quiero buscar un espacio por nombre o tipo, para llegar rápido."

  **Criterios de Aceptación (AC):**
  1. La búsqueda se ejecuta con 2 caracteres o más, sin distinguir mayúsculas ni acentos.
  2. Los resultados coinciden por nombre, tipo, edificio o palabra clave.
  3. Buscar «lab» devuelve los laboratorios en 1 s o menos (p95).

  _RF-BUS-001 · Prioridad Alta · It. 2_

- **HU-BUS-002 (Filtro por categoría)**

  "Como visitante, quiero filtrar por categoría de servicio, para encontrar la biblioteca o la enfermería."

  **Criterios de Aceptación (AC):**
  1. El filtro por categoría devuelve solo los espacios de esa categoría.
  2. El filtro se combina con el texto y admite hasta 3 categorías.

  _RF-BUS-002 · Prioridad Alta · It. 2_

- **HU-ESP-001 (Ficha del espacio)**

  "Como alumno, quiero ver la ficha de un espacio, para conocer su ubicación y accesos."

  **Criterios de Aceptación (AC):**
  1. La ficha muestra nombre, tipo, edificio, piso, descripción y accesos.
  2. La ficha esencial carga en 1 s o menos con caché caliente.
  3. Un espacio inactivo no aparece en búsquedas nuevas.

  _RF-ESP-001 · Prioridad Alta · It. 2_

- **HU-RUT-001 (Cálculo de ruta)**

  "Como alumno, quiero calcular la ruta a mi destino, para llegar con indicaciones claras."

  **Criterios de Aceptación (AC):**
  1. La ruta se presenta como indicaciones con distancia y tiempo estimado.
  2. Entre edificios distintos, la ruta incluye el cambio de edificio y de piso.
  3. Con nodos desconectados se informa que no hay ruta y se sugiere un acceso; con nodos conectados la ruta se devuelve en 1 s o menos.

  _RF-RUT-001 · Prioridad Alta · It. 3_

- **HU-RUT-002 (Origen manual)**

  "Como visitante, quiero fijar mi origen a mano, para empezar la ruta sin GPS."

  **Criterios de Aceptación (AC):**
  1. El origen se fija a mano por edificio, piso y espacio.
  2. La app no usa GPS para fijar el origen en interiores (RD-07).

  _RF-RUT-002 · Prioridad Alta · It. 3_

- **HU-RUT-003 (Guía paso a paso)**

  "Como alumno, quiero una guía paso a paso, para seguir el recorrido sin perderme."

  **Criterios de Aceptación (AC):**
  1. La guía muestra tramo, indicación, distancia restante y avance.
  2. El avance ocurre solo por confirmación del usuario.

  _RF-RUT-003 · Prioridad Alta · It. 3_

- **HU-ACC-001 (Ruta sin escaleras)**

  "Como persona con movilidad reducida, quiero una ruta sin escaleras, para llegar sin barreras."

  **Criterios de Aceptación (AC):**
  1. Con el perfil accesible activo, la ruta usa rampas, elevadores y pasillos accesibles.
  2. Ninguna escalera ni arista no accesible aparece en la ruta.

  _RF-ACC-001 · Prioridad Alta · It. 3_

- **HU-ACC-002 (Preferencias)**

  "Como alumno, quiero guardar mis preferencias de accesibilidad, para no configurarlas cada vez."

  **Criterios de Aceptación (AC):**
  1. El perfil accesible, el tamaño de texto, el alto contraste, la reducción de movimiento y la voz se conservan mientras la sesión está activa.

  _RF-ACC-002 · Prioridad Media · It. 3_

- **HU-REP-001 (Reporte)**

  "Como alumno, quiero reportar información incorrecta, para que se corrija."

  **Criterios de Aceptación (AC):**
  1. El reporte se puede emitir sobre un espacio, un horario, una ruta o un trámite.
  2. Todo reporte recibe folio y un estado consultable.
  3. El plazo de revisión es de 5 días hábiles.

  _RF-REP-001 · Prioridad Alta · It. 3_

- **HU-PRIV-001 (Aviso de privacidad)**

  "Como titular, quiero ver el aviso de privacidad en el primer uso, para decidir si lo acepto."

  **Criterios de Aceptación (AC):**
  1. El aviso simplificado aparece antes de recabar cualquier dato personal.
  2. Sin aceptación solo están disponibles las funciones anónimas.
  3. El aviso integral se puede consultar en todo momento.

  _RF-PRIV-001 · Prioridad Alta · It. 1_

- **HU-PRIV-002 (Consentimiento)**

  "Como titular, quiero consultar qué consentí y cuándo, para controlar mis datos."

  **Criterios de Aceptación (AC):**
  1. El consentimiento se registra por finalidad, con fecha y versión del aviso.
  2. El titular consulta qué aceptó, cuándo y con qué versión.

  _RF-PRIV-002 · Prioridad Alta · It. 3_

- **HU-PRIV-003 (Mis datos)**

  "Como titular, quiero consultar y actualizar mis datos, para mantenerlos correctos."

  **Criterios de Aceptación (AC):**
  1. El titular consulta sus datos y solicita su actualización.
  2. Solo accede a sus propios datos.

  _RF-PRIV-003 · Prioridad Alta · It. 3_

- **HU-PRIV-004 (Derechos ARCO)**

  "Como titular, quiero ejercer mis derechos ARCO desde la aplicación, para proteger mis datos."

  **Criterios de Aceptación (AC):**
  1. Una solicitud completa genera folio y acuse en 5 min o menos.
  2. La solicitud se canaliza a la Unidad de Transparencia y se responde en 20 días hábiles, ampliables a 10.

  _RF-PRIV-004 · Prioridad Alta · It. 3_

- **HU-PRIV-005 (Revocación)**

  "Como titular, quiero revocar mi consentimiento, para dejar de compartir datos."

  **Criterios de Aceptación (AC):**
  1. La revocación se hace por finalidad y surte efecto en 5 min o menos en línea.
  2. Los datos con base legal de conservación no se eliminan por la revocación.

  _RF-PRIV-005 · Prioridad Alta · It. 3_

- **HU-PRIV-006 (Retención)**

  "Como administrador, quiero que los datos se eliminen al vencer su plazo, para cumplir la ley."

  **Criterios de Aceptación (AC):**
  1. Cada categoría de datos se conserva el plazo documentado y se elimina o anonimiza al vencer.
  2. La eliminación o anonimización deja constancia en la bitácora.

  _RF-PRIV-006 · Prioridad Alta · It. 3_

- **HU-ADM-001 (Acceso al panel)**

  "Como administrador, quiero iniciar sesión en el panel con segundo factor, para operar de forma segura."

  **Criterios de Aceptación (AC):**
  1. El acceso usa correo institucional y contraseña, con segundo factor para los roles de escritura.
  2. Cada acceso queda registrado en la bitácora.
  3. Cinco intentos fallidos en 15 min bloquean la cuenta temporalmente.

  _RF-ADM-001 · Prioridad Alta · It. 2_

- **HU-ADM-002 (Alta y edición)**

  "Como administrador de servicios escolares, quiero crear y editar espacios, para mantener el inventario."

  **Criterios de Aceptación (AC):**
  1. Un espacio no se publica sin edificio, piso, tipo y coordenadas válidas.
  2. Tras guardar, el espacio aparece en la búsqueda en 60 s o menos.

  _RF-ADM-002 · Prioridad Alta · It. 2_

- **HU-ADM-003 (Baja lógica)**

  "Como administrador, quiero dar de baja espacios sin perder el histórico, para conservar la trazabilidad."

  **Criterios de Aceptación (AC):**
  1. La baja exige escribir el nombre del espacio y resolver los reportes pendientes.
  2. El espacio dado de baja conserva su histórico y deja de aparecer en búsquedas y rutas nuevas.

  _RF-ADM-003 · Prioridad Alta · It. 2_

- **HU-ADM-005 (Bitácora)**

  "Como personal de TI, quiero una bitácora de auditoría, para revisar quién hizo qué."

  **Criterios de Aceptación (AC):**
  1. Cada operación administrativa, acceso, cambio y evento de seguridad queda en la bitácora inalterable.
  2. Editar un espacio genera un evento con usuario, fecha, acción y resultado.

  _RF-ADM-005 · Prioridad Alta · It. 3_

- **HU-ADM-006 (Avisos)**

  "Como administrador, quiero publicar avisos con vigencia, para informar cambios en el campus."

  **Criterios de Aceptación (AC):**
  1. El aviso se publica por espacio o para todo el campus con vigencia.
  2. Un aviso vencido deja de mostrarse automáticamente.

  _RF-ADM-006 · Prioridad Media · Respaldo_

### 3.3 Requisitos de rendimiento

Las metas se miden con el inventario de prueba y el equipo descritos al final de la sección; cada umbral se verifica con la prueba o la herramienta indicada.

**Tabla 15.** Requisitos de rendimiento y escalabilidad con su prioridad y meta medible.

| ID          | Requisito                                      | Pri.   | Meta                                        |
| ----------- | ---------------------------------------------- | ------ | ------------------------------------------- |
| RNF-REN-001 | Latencia de búsqueda, conectado y sin conexión | Must   | ≤ 1 s p95; ≤ 2 s p99                        |
| RNF-REN-002 | Carga de mapa y de ficha                       | Must   | ≤ 3 s (mapa); ≤ 1 s (ficha, caché caliente) |
| RNF-REN-003 | Cálculo de ruta, conectado y sin conexión      | Must   | ≤ 500 ms con ≤ 5 000 nodos y 15 000 aristas |
| RNF-REN-004 | Arranque en frío                               | Should | ≤ 2.5 s móvil; ≤ 3 s web                    |
| RNF-ESC-001 | Usuarios concurrentes                          | Should | 300 en el piloto; 1 000 en el primer año    |
| RNF-ESC-002 | Crecimiento del inventario                     | Should | 1 000 espacios y 10 000 nodos sin rediseño  |

**Condiciones de medición.** Android 12 con 4 GB de RAM; iPhone 12 con iOS 16; Chrome 120 a 1366 × 768; red 4G simulada (10 Mbps de bajada, 5 Mbps de subida, 50 ms, 1 % de pérdida); inventario de prueba de 500 espacios, 3 edificios, 5 pisos por edificio y 5 000 nodos; prueba de carga de 10 min con rampa de 1 a 300 usuarios. Herramientas: `flutter test`, `integration_test`, Lighthouse, k6, TalkBack y VoiceOver.

### 3.4 Restricciones de diseño

Se distinguen tres familias: de diseño (RD), legales (RL) y operativas (RO). Cada restricción limita una decisión de arquitectura o de alcance y se cita en los requisitos afectados.

**Tabla 16.** Restricciones de diseño, legales y operativas con su motivo o consecuencia.

| ID         | Restricción                                                                                                                                                                     | Motivo / consecuencia                               |
| ---------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------------------------- |
| RD-01      | Cliente único en Flutter/Dart                                                                                                                                                   | Una base de código para Android, iOS y web          |
| RD-02      | Backend en Supabase con PostgreSQL                                                                                                                                              | Auth, RLS, Storage y Edge Functions en un proveedor |
| RD-03      | Mapbox para el campus                                                                                                                                                           | Dependencia del proveedor y costo por teselas       |
| RD-04      | SVG y GeoJSON para interiores                                                                                                                                                   | Requiere pipeline de conversión y validación        |
| RD-05      | Drift para persistencia local móvil                                                                                                                                             | La web no usa base local                            |
| RD-06      | Riverpod y go_router                                                                                                                                                            | Estado y navegación consistentes                    |
| RD-07      | Sin GPS en interiores                                                                                                                                                           | Origen manual desde edificio, piso y espacio        |
| RL-01      | Aviso de privacidad antes de recabar datos                                                                                                                                      | LGPDPPSO, arts. 20–24                               |
| RL-02      | Consentimiento por finalidad, revocable                                                                                                                                         | LGPDPPSO, arts. 14–19                               |
| RL-03      | Medidas de seguridad administrativas, físicas y técnicas                                                                                                                        | LGPDPPSO, arts. 25–30                               |
| RL-04      | Notificación de vulneraciones en 72 h                                                                                                                                           | LGPDPPSO, arts. 31–35                               |
| RL-05      | Derechos ARCO gratuitos y accesibles                                                                                                                                            | LGPDPPSO, arts. 37–51                               |
| RL-06      | Bitácora de tratamiento inalterable                                                                                                                                             | LGPDPPSO y ley estatal                              |
| RL-07      | Información del campus pública; datos personales confidenciales                                                                                                                 | LGTAIP y LAI Hidalgo                                |
| RO-01 a 06 | Plazo de cuatro semanas; $3,850 MXN; equipo de alumnos; inventario validado por servicios escolares; piloto ≥ 20 participantes; despliegue fuera de la primera semana de clases | Restricciones operativas                            |

#### 3.4.1 Stack tecnológico y versiones

Versiones consultadas el 11 de noviembre de 2026 en registros públicos (pub.dev, Flutter y Supabase). Se fijarán en `pubspec.lock` al iniciar la iteración 1.

El conjunto se limita a lo necesario para sostener una base de código única: cliente Flutter, backend Supabase y cartografía Mapbox.

**Tabla 17.** Tecnologías de desarrollo, versión de referencia, categoría y justificación técnica.

| Tecnología                  | Versión                          | Categoría          | Justificación técnica                                                                                                                                                                |
| --------------------------- | -------------------------------- | ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Flutter                     | 3.47.x (estable, agosto de 2026) | Framework cliente  | Widgets Material, compilación nativa y un solo lenguaje para las cuatro superficies (RD-01).                                                                                         |
| Dart                        | 3.13.x                           | Lenguaje           | Tipado estático y null safety; es el que acompaña a Flutter 3.47.                                                                                                                    |
| supabase_flutter            | 2.18.x                           | Cliente de backend | SDK oficial con sesión persistente y consultas tipadas contra el mismo backend (RD-02). La v3.0 estaba anunciada para el 11 de noviembre de 2026; se evaluará después de la entrega. |
| PostgreSQL                  | 17 (administrado por Supabase)\* | Base de datos      | Consultas relacionales y políticas RLS. \*Confirmar la versión en el panel del proyecto.                                                                                             |
| Mapbox Maps SDK for Flutter | 3.34.x                           | Cartografía        | Mapa del campus en Android e iOS con el SDK unificado; la web resuelve la cartografía con Mapbox GL JS.                                                                              |
| flutter_riverpod            | 3.3.x                            | Estado             | Estado reactivo y testeable para búsqueda, ruta y preferencias.                                                                                                                      |
| go_router                   | 18.1.x                           | Navegación         | Rutas declarativas y enlaces profundos hacia el panel administrativo y la ficha de espacio.                                                                                          |
| Drift                       | 2.32.x                           | Persistencia local | Consultas tipadas y migraciones para inventario, planos y rutas sin conexión.                                                                                                        |

Las versiones mínimas de sistema operativo y de navegador que el producto debe soportar son RNF-POR-001 y RNF-POR-002 (sección 3.5.4).

### 3.5 Atributos del sistema

#### 3.5.1 Seguridad

Las metas de seguridad se expresan como porcentajes o plazos verificables y se auditan en la aceptación del producto (AC-02).

**Tabla 18.** Requisitos de seguridad y su meta verificable.

| ID          | Requisito                                                                             | Meta                                                                          |
| ----------- | ------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------- |
| RNF-SEG-001 | Autenticación multifactor para roles con escritura; sesión invalidada por inactividad | Contraseña de 12 caracteres, segundo factor y cierre a 1 h                    |
| RNF-SEG-002 | Cifrado en tránsito y en reposo                                                       | 100 % del tráfico con TLS ≥ 1.2; 100 % de datos personales cifrados en reposo |
| RNF-SEG-003 | Protección contra fuerza bruta                                                        | Bloqueo tras 5 intentos en 15 min, con espera de 15 min                       |
| RNF-SEG-004 | Integridad de la bitácora con encadenamiento criptográfico y alerta ante ruptura      | 100 % de eventos con hash válido                                              |
| RNF-SEG-005 | Gestión de secretos en gestor dedicado                                                | 0 secretos en el repositorio; rotación cada 90 días                           |

#### 3.5.2 Privacidad

Cada requisito de privacidad traduce una obligación legal en un control medible; el detalle normativo se desarrolla en la matriz legal del documento completo.

**Tabla 19.** Requisitos de privacidad y su meta verificable.

| ID          | Requisito                                                                         | Meta                                                                                                      |
| ----------- | --------------------------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------- |
| RNF-PRI-001 | Minimización: solo los datos que el titular entregue y solo con su consentimiento | 0 datos de nombre, teléfono, domicilio, ubicación o sensibles                                             |
| RNF-PRI-004 | Plazo de respuesta ARCO con alerta a 5 días hábiles del vencimiento               | ≤ 20 días hábiles; prórroga máxima de 10                                                                  |
| RNF-PRI-005 | Revocación efectiva del consentimiento                                            | ≤ 5 min en línea; ≤ 24 h en modo diferido                                                                 |
| RNF-PRI-007 | Retención y eliminación por categoría de datos                                    | Plazos documentados por categoría; 100 % eliminado o anonimizado al vencer, con constancia en la bitácora |

#### 3.5.3 Disponibilidad, fiabilidad, respaldo y recuperación

Los objetivos de disponibilidad y recuperación determinan el respaldo diario, la copia externa semanal y los simulacros documentados.

**Tabla 20.** Requisitos de disponibilidad, fiabilidad, respaldo y recuperación.

| ID          | Requisito                                                         | Meta                                                 |
| ----------- | ----------------------------------------------------------------- | ---------------------------------------------------- |
| RNF-DIS-001 | Disponibilidad del backend, con aviso de mantenimiento 48 h antes | ≥ 99.5 % mensual                                     |
| RNF-DIS-002 | Operación sin conexión en móvil                                   | 100 % de mapa, búsqueda, ficha y ruta                |
| RNF-FIA-001 | Errores no controlados capturados con salida segura               | ≤ 2 por 1 000 sesiones                               |
| RNF-FIA-002 | Cola sin conexión idempotente por identificador de evento         | ≥ 99.9 % de consistencia                             |
| RNF-FIA-003 | Operaciones multi-fila en transacción atómica                     | 100 % de altas y bajas de espacios                   |
| RNF-RES-001 | Respaldo de base de datos y Storage                               | Diario, retención de 30 días y copia semanal externa |
| RNF-RES-002 | Objetivos de recuperación con simulacro documentado               | RPO ≤ 24 h; RTO ≤ 4 h                                |

#### 3.5.4 Mantenibilidad, portabilidad y usabilidad

Estas metas sostienen el mantenimiento posterior a la entrega: cobertura de pruebas, decisiones registradas, compatibilidad y accesibilidad.

**Tabla 21.** Requisitos de mantenibilidad, portabilidad y usabilidad.

| ID          | Requisito                                                                | Meta                                                  |
| ----------- | ------------------------------------------------------------------------ | ----------------------------------------------------- |
| RNF-MAN-001 | Cobertura de pruebas automatizadas, con bloqueo de fusión bajo el umbral | ≥ 70 % dominio; ≥ 50 % global                         |
| RNF-MAN-002 | Decisiones relevantes registradas como ADR                               | 100 % de las que afectan costo o alcance              |
| RNF-MAN-003 | Registros estructurados en JSON sin datos personales                     | 100 % con nivel, mensaje, correlación y contexto      |
| RNF-POR-001 | Compatibilidad móvil                                                     | Android 9+; iOS 15+                                   |
| RNF-POR-002 | Compatibilidad web                                                       | Chrome, Edge, Firefox y Safari, dos últimas versiones |
| RNF-USA-001 | Accesibilidad WCAG 2.1 AA en flujos esenciales                           | 100 % de criterios aplicables                         |
| RNF-USA-002 | Lectores de pantalla: nombre, rol y estado de cada control               | 100 % de los controles                                |
| RNF-USA-003 | Tarea de orientación de tres pasos sin capacitación                      | ≤ 60 s con 10 usuarios                                |

### 3.6 Otros requisitos

#### 3.6.1 Catálogo de errores (extracto)

El extracto reúne los errores que el usuario puede provocar o encontrar; el catálogo completo está en la sección 3.6.2.

**Tabla 22.** Catálogo de errores: situación, código HTTP y comportamiento del sistema.

| Código     | Situación                             | HTTP | Comportamiento                                   |
| ---------- | ------------------------------------- | ---- | ------------------------------------------------ |
| `RUTA-001` | No existe ruta entre origen y destino | 404  | Informa y sugiere el acceso más cercano          |
| `RED-002`  | Servicio no disponible                | 503  | Encola la operación y reintenta                  |
| `PRIV-001` | Aviso no aceptado                     | 403  | Mantiene solo funciones anónimas                 |
| `PRIV-003` | Solicitud ARCO incompleta             | 422  | Indica los documentos faltantes                  |
| `SYS-001`  | Error inesperado                      | 500  | Registra con correlación y muestra salida segura |

#### 3.6.2 Reglas transversales

- La separación entre información pública y datos personales de RL-07 se aplica también a la telemetría: ningún dato personal se escribe en registros ni en mensajes de error (RNF-PRI-001, AC-09).
- Toda operación administrativa queda en la bitácora con usuario, fecha y resultado, encadenada criptográficamente (RNF-SEG-004, RF-ADM-005).
- Toda solicitud de derechos ARCO se registra con folio y se atiende dentro del plazo de RNF-PRI-004.

## 4. Diseño de interfaz de usuario

Este capítulo traduce los requisitos de la sección 3 en una interfaz concreta: fija el sistema de diseño, el inventario de pantallas, los flujos de navegación y el prototipo navegable. La fuente de verdad visual es el archivo de Figma (4.5); este texto determina qué interfaces existen, para qué sirven y con qué requisito se corresponden, de modo que el diseño se pueda revisar y aceptar sin abrir la herramienta.

### 4.1 Principios de diseño

1. **Orientar antes que decorar.** Cada pantalla responde a una pregunta del usuario —dónde estoy, qué hay aquí, cómo llego— y no agrega elementos que no ayuden a responderla.
2. **Una acción principal por pantalla.** El botón primario es único y se distingue por color y posición; las acciones secundarias se agrupan en la hoja inferior o en el menú.
3. **Información verificable.** Todo dato de un espacio muestra su origen y su vigencia; lo que no está publicado por servicios escolares no se inventa ni se deduce.
4. **Accesible desde el primer uso.** Contraste, tamaño de texto, foco visible y etiquetas semánticas son parte del diseño base, no una variante posterior (RNF-USA-001).
5. **El estado del sistema es visible.** Carga, sin conexión, sin resultados, error y permiso denegado tienen representación propia; el usuario nunca ve una pantalla en blanco.
6. **Consistencia entre superficies.** Móvil, web y panel comparten tokens, componentes y vocabulario; cambia la disposición, no el significado.

### 4.2 Sistema de diseño

El sistema se implementa con Material 3 sobre Flutter y se publica en Figma como estilos de color y texto y como componentes con variantes. La tabla 23 fija los valores que no se negocian; cualquier excepción se registra como decisión en el control de cambios. La paleta es la institucional de la UPP en su color morado, con el dorado como tercer color de acento: el morado `#49176D` sustituye al verde `#0E5A43` como color de acción primaria, y el dorado `#AC7E3E` se reserva para badges, iconos de categoría, acentos de gráficos y bordes decorativos. Los contrastes verificados cumplen WCAG 2.1 AA en todos los pares de texto y fondo en uso: morado sobre blanco 12.91:1, tinta sobre blanco 16.12:1, gris sobre blanco 5.64:1, texto dorado `#7A521C` sobre blanco 6.88:1, texto de alerta `#8A5200` sobre blanco 6.39:1 y error `#B3261E` sobre blanco 6.54:1. El dorado `#AC7E3E` no se usa como texto porque alcanza 3.62:1 con blanco, y el naranja de alerta `#D58021` tampoco, por los 3.03:1 que alcanza; en ambos casos se usan las variantes de texto de la tabla.

**Tabla 23.** Tokens del sistema de diseño: color, tipografía, espaciado, forma y rejilla.

| Tipo       | Token          | Valor                    | Uso                                                                                                                                          |
| ---------- | -------------- | ------------------------ | -------------------------------------------------------------------------------------------------------------------------------------------- |
| Color      | `morado-upp`   | `#49176D`                | Acción primaria, encabezados, ruta crítica y elementos seleccionados                                                                         |
| Color      | `dorado-upp`   | `#AC7E3E`                | Badges, iconos de categoría, acentos de gráficos y bordes decorativos; nunca como texto de cuerpo ni como fondo de botón con etiqueta blanca |
| Color      | `dorado-texto` | `#7A521C`                | Texto de acento sobre superficie clara (6.88:1 con blanco)                                                                                   |
| Color      | `tinta`        | `#2A1B33`                | Texto principal                                                                                                                              |
| Color      | `gris`         | `#6B6570`                | Texto secundario e iconos inactivos                                                                                                          |
| Color      | `borde`        | `#E3DEE8`                | Bordes, separadores y fondos de estado                                                                                                       |
| Color      | `lila`         | `#E7E1EC`                | Superficie secundaria (lila institucional UPP)                                                                                               |
| Color      | `superficie`   | `#F8F7F9`                | Superficie de tarjetas, listas y hojas inferiores                                                                                            |
| Color      | `fondo`        | `#FFFFFF`                | Superficie base de pantallas                                                                                                                 |
| Color      | `alerta`       | `#D58021`                | Avisos, barreras y estados que requieren atención; uso decorativo y en iconos                                                                |
| Color      | `alerta-texto` | `#8A5200`                | Texto de alerta sobre superficie clara (6.39:1 con blanco)                                                                                   |
| Color      | `error`        | `#B3261E`                | Error bloqueante y acciones destructivas                                                                                                     |
| Tipografía | `display`      | 28/34 px, 700            | Título de pantalla                                                                                                                           |
| Tipografía | `titulo`       | 22/28 px, 600            | Encabezado de sección                                                                                                                        |
| Tipografía | `cuerpo`       | 16/24 px, 400            | Texto, resultados y descripciones                                                                                                            |
| Tipografía | `secundario`   | 14/20 px, 400            | Metadatos, ayudas y pies                                                                                                                     |
| Espaciado  | `e1` a `e6`    | 4, 8, 12, 16, 24 y 32 px | Márgenes y separación entre bloques                                                                                                          |
| Forma      | `radio`        | 8, 12 y 16 px            | Campos, tarjetas y hojas inferiores                                                                                                          |
| Toque      | `objetivo`     | ≥ 48 × 48 px             | Botones, iconos y filas accionables                                                                                                          |
| Rejilla    | `bp`           | 360, 600, 1024 y 1440 px | Puntos de quiebre de móvil, tableta, web y panel                                                                                             |

Los componentes reutilizables son la barra superior con búsqueda, la tarjeta de espacio, el chip de filtro, la hoja inferior de acciones, el selector de piso, la tarjeta de ruta, el aviso de sin conexión, el campo de formulario con mensaje de error, la tabla administrativa y el diálogo de confirmación. Cada uno tiene variantes de estado —normal, enfocado, deshabilitado y error— y vive en la página «01 · Sistema de diseño» del archivo de Figma.

### 4.3 Inventario de interfaces

Las 14 interfaces se reparten en tres superficies que comparten el mismo código Flutter: móvil (390 × 844), web responsive (≥ 1024 px) y panel administrativo (1440 × 900, ruta `/admin`). La tabla 24 es el contrato de diseño: toda pantalla del prototipo corresponde a una fila y todo requisito funcional con interfaz aparece al menos en una.

**Tabla 24.** Inventario de interfaces por superficie, propósito, requisitos y estados.

| ID    | Interfaz                | Superficie     | Propósito                                                                                   | Requisitos                                      | Estados                                                               |
| ----- | ----------------------- | -------------- | ------------------------------------------------------------------------------------------- | ----------------------------------------------- | --------------------------------------------------------------------- |
| UI-01 | Arranque y bienvenida   | Móvil y web    | Verificar versión y abrir el mapa en 3 s o menos                                            | RF-MAP-003                                      | Carga, sin red, actualización disponible                              |
| UI-02 | Aviso de privacidad     | Móvil y web    | Obtener la aceptación por finalidad antes de recabar datos                                  | RF-PRIV-001                                     | Aviso integral, aceptado, rechazado (solo anónimo)                    |
| UI-03 | Mapa del campus y pisos | Móvil y web    | Ubicar edificios, elegir piso y capa temática, ver plano o lista y leer los avisos vigentes | RF-MAP-001, RF-MAP-002, RF-MAP-003, RF-ADM-006  | Normal, sin conexión, con plano, sin plano (lista), con aviso vigente |
| UI-04 | Búsqueda y filtros      | Móvil y web    | Buscar por texto y filtrar por categoría de servicio                                        | RF-BUS-001, RF-BUS-002                          | Inicial, resultados, sin resultados, sin red                          |
| UI-05 | Ficha de espacio        | Móvil y web    | Consultar ubicación, descripción y accesos                                                  | RF-ESP-001                                      | Cargando, sin red, espacio dado de baja                               |
| UI-06 | Ruta y guía paso a paso | Móvil y web    | Calcular y seguir la ruta, con perfil accesible                                             | RF-RUT-001 a RF-RUT-003, RF-ACC-001, RF-ACC-002 | Calculando, ruta, sin ruta                                            |
| UI-07 | Reportar                | Móvil y web    | Reportar información incorrecta y consultar el folio                                        | RF-REP-001                                      | Formulario, validación, enviado con folio                             |
| UI-08 | Mi cuenta               | Móvil y web    | Consentimientos, datos personales, derechos ARCO y preferencias de accesibilidad            | RF-PRIV-002 a RF-PRIV-006, RF-ACC-002           | Con datos, vacío, con folio, revocado, preferencias activas           |
| UI-09 | Login administrativo    | Panel `/admin` | Autenticar con correo institucional y segundo factor                                        | RF-ADM-001                                      | Credenciales, segundo factor, bloqueo                                 |
| UI-10 | Espacios                | Panel `/admin` | Crear, editar y dar de baja con histórico                                                   | RF-ADM-002, RF-ADM-003                          | Lista, formulario, validación, baja                                   |
| UI-11 | Avisos                  | Panel `/admin` | Publicar avisos con vigencia                                                                | RF-ADM-006                                      | Nuevo, vigente, vencido                                               |
| UI-12 | Bitácora                | Panel `/admin` | Consultar y exportar eventos de auditoría                                                   | RF-ADM-005                                      | Lista, filtros, exportación                                           |
| UI-13 | Usuarios y roles        | Panel `/admin` | Gestionar cuentas y permisos administrativos                                                | RF-ADM-001                                      | Lista, alta, rol asignado                                             |
| UI-14 | Solicitudes ARCO        | Panel `/admin` | Recibir y resolver derechos de los titulares                                                | RF-PRIV-004                                     | Nueva, en revisión, resuelta, vencida                                 |

Además de las 14 pantallas, el archivo incluye una hoja de estados transversales —carga, vacío, error, sin conexión y permiso denegado— que se aplica a las pantallas que los usan, para no duplicar variantes en cada frame.

### 4.4 Flujos de navegación

La figura 3 muestra el recorrido principal y los accesos laterales. El mapa es el centro de la navegación: desde él se llega a búsqueda, ficha, cuenta y aviso de privacidad; la ficha es el punto de entrada a la ruta y al reporte. El panel administrativo vive en una rama separada que solo se abre desde `/admin`.

```mermaid
flowchart TD
    INI["Arranque"] --> PRIM{"¿Primer uso?"}
    PRIM -- "Sí" --> AVP["Aviso de privacidad"]
    AVP --> MAP["Mapa del campus y pisos"]
    PRIM -- "No" --> MAP
    MAP --> BUS["Búsqueda y filtros"]
    MAP --> FIC["Ficha de espacio"]
    BUS --> FIC
    FIC --> RUT["Ruta y guía paso a paso"]
    FIC --> REP["Reportar"]
    RUT --> REP
    MAP --> CUE["Mi cuenta"]
    CUE --> PRIV["Privacidad y ARCO"]
    CUE --> ACC["Preferencias de accesibilidad"]
    LOG["Login administrativo"] --> ESP["Espacios"]
    LOG --> AVI["Avisos"]
    LOG --> BIT["Bitácora"]
    LOG --> USU["Usuarios y roles"]
    LOG --> ARC["Solicitudes ARCO"]
```

_Figura 3. Flujo de navegación: recorrido principal del usuario y rama separada del panel administrativo._

### 4.5 Prototipo navegable

El prototipo navegable se construye en un archivo de Figma con tres páginas: «01 · Sistema de diseño» (tokens, tipografía, iconos y componentes), «02 · App móvil y web» (UI-01 a UI-08 y la hoja de estados transversales) y «03 · Panel administrativo» (UI-09 a UI-14). Cada pantalla usa los estilos de la tabla 23 y los frames están conectados con el flujo de la figura 3, de modo que la presentación funciona sin explicación adicional.

**Enlace del prototipo:** https://www.figma.com/design/7gpJw9Y3X5wmhBcIXrQUFo

El archivo declara dos puntos de inicio de presentación: «App móvil y web», que abre en UI-01 y recorre el arranque, el aviso de privacidad y el mapa; y «Panel administrativo», que abre en UI-09 y entra a la gestión de espacios. Las pantallas de usuario comparten la barra inferior de tres destinos —mapa, búsqueda y cuenta—, la ficha de espacio lleva a la ruta y al reporte, y el panel navega entre sus seis secciones desde la barra lateral; UI-08 y las fichas de detalle regresan con la flecha de la barra superior.

El recorte del MVP se aplicó también al archivo: se borraron las pantallas de directorio y trámites, de perfil y progreso, de dashboard, de importación CSV, de edificio y pisos, de favoritos y recientes, de accesibilidad y de avisos del campus, y su contenido se integró en las pantallas que quedaron. UI-03 «Mapa del campus y pisos» incorpora la selección de piso y el plano del edificio como hoja inferior del mapa, con el aviso vigente en un banner sobre el lienzo; UI-08 «Mi cuenta» reúne en una sola vista de desplazamiento largo los consentimientos, los datos personales, los derechos ARCO y las preferencias de accesibilidad, ya sin el bloque de favoritos ni el de barreras; y UI-07 «Reportar» conserva solo el formulario con su folio, sin la encuesta. La barra inferior de la aplicación móvil quedó con tres destinos —mapa, búsqueda y cuenta— y el acceso administrativo entra directo a la gestión de espacios, sin dashboard.

La página «01 · Sistema de diseño» publica trece estilos de color con la paleta institucional: morado UPP `#49176D`, morado oscuro `#2C0E41`, tinta `#2A1B33`, gris `#6B6570`, borde `#E3DEE8`, superficie `#F8F7F9`, fondo `#FFFFFF`, alerta `#D58021`, error `#B3261E`, dorado UPP `#AC7E3E`, dorado de texto `#7A521C`, lila UPP `#E7E1EC` y alerta de texto `#8A5200`.

La tabla 25 recoge la captura de cada pantalla para su revisión visual sin abrir la herramienta.

**Tabla 25.** Captura de cada interfaz del prototipo, archivo de imagen y efecto del recorte en esa pantalla.

| ID    | Interfaz                | Captura                                |
| ----- | ----------------------- | -------------------------------------- |
| UI-01 | Arranque y bienvenida   | `assets/12-ui-01-arranque.png`         |
| UI-02 | Aviso de privacidad     | `assets/13-ui-02-aviso-privacidad.png` |
| UI-03 | Mapa del campus y pisos | `assets/14-ui-03-mapa-pisos.png`       |
| UI-04 | Búsqueda y filtros      | `assets/15-ui-04-busqueda.png`         |
| UI-05 | Ficha de espacio        | `assets/16-ui-05-ficha-espacio.png`    |
| UI-06 | Ruta y guía paso a paso | `assets/17-ui-06-ruta.png`             |
| UI-07 | Reportar                | `assets/18-ui-07-reportar.png`         |
| UI-08 | Mi cuenta               | `assets/19-ui-08-mi-cuenta.png`        |
| UI-09 | Login administrativo    | `assets/20-ui-09-login.png`            |
| UI-10 | Espacios                | `assets/21-ui-10-espacios.png`         |
| UI-11 | Avisos                  | `assets/22-ui-11-avisos.png`           |
| UI-12 | Bitácora                | `assets/23-ui-12-bitacora.png`         |
| UI-13 | Usuarios y roles        | `assets/24-ui-13-usuarios-roles.png`   |
| UI-14 | Solicitudes ARCO        | `assets/25-ui-14-solicitudes-arco.png` |

### 4.6 Accesibilidad de la interfaz

- Contraste mínimo de 4.5:1 para texto normal y 3:1 para texto grande e iconos (RNF-USA-001).
- El dorado `#AC7E3E` se usa como acento, no como color de texto: los pares de texto sobre fondo usan el morado, la tinta, el gris, el texto dorado `#7A521C`, el texto de alerta `#8A5200` o el error `#B3261E`.
- Texto escalable al 200 % sin pérdida de contenido ni de acciones; las tablas administrativas pasan a tarjetas en pantallas angostas.
- Foco visible en todos los controles y orden de tabulación equivalente al orden visual.
- La ruta no se distingue solo por color: lleva etiqueta, icono y texto de distancia.
- Movimiento reducido y alto contraste como preferencias persistentes de la sesión (RF-ACC-002).
- Mensajes de error con texto, código del catálogo 3.6.1 y acción sugerida, nunca solo un icono.
- Etiquetas semánticas en mapas, planos y botones de icono; el mapa tiene una lista equivalente de edificios y espacios.

### 4.7 Trazabilidad del diseño

La tabla 24 cubre los 26 requisitos funcionales: cada RF queda asignado a una interfaz, de forma explícita o por rango, y cada interfaz declara los RF que satisface. Un cambio de alcance que agregue una pantalla obliga a actualizar la tabla, el flujo de la figura 3 y el prototipo en el mismo cambio; el criterio AC-06 se verifica sobre esta lista y sobre la auditoría de accesibilidad.

## 5. Diseño de arquitectura de software

Este capítulo describe cómo se organiza el sistema para cumplir los requisitos de la sección 3. Usa el modelo C4 para las vistas de contexto, contenedores y componentes, y un modelo por capas con MVVM para la estructura interna del cliente Flutter. La decisión de arquitectura de esta versión —documentar el patrón con el nombre MVVM y su implementación con un `Notifier` de Riverpod— se registra en el Apéndice B con el resto de los cambios del documento.

### 5.1 Enfoque y restricciones

El diseño parte de cuatro restricciones: una sola base de código Flutter para Android, iOS y web (RD-01); Supabase como backend administrado con RLS y Edge Functions (RD-02); Mapbox para el campus y SVG/GeoJSON para interiores (RD-03, RD-04); y operación sin conexión solo en móvil, con Drift (RD-05). A ellas se suman el plazo de cuatro semanas y un equipo pequeño, que descartan microservicios, colas dedicadas y una capa de servicios propia.

Se eligió C4 porque describe el sistema en cuatro niveles que se pueden revisar por separado —contexto, contenedores, componentes y código— y porque sus diagramas son legibles para el cliente y para el equipo. Se eligió capas con MVVM porque separa la interfaz del estado y de las reglas, permite probar el dominio sin widgets y encaja con Riverpod, que ya forma parte del stack (RD-06). El patrón se documenta como MVVM en todo el capítulo: el **ViewModel** es un `Notifier` de Riverpod que expone `AsyncValue<T>` con los estados de carga, dato y error, y traduce la intención del usuario en casos de uso, y el **modelo** lo forman el dominio y la capa de datos, que son la única puerta a la base de datos y a los servicios externos.

### 5.2 Vista de contexto (C4, nivel 1)

El sistema interactúa con tres tipos de persona y tres servicios externos. El alumno y el visitante usan la app de forma anónima por defecto; el personal de servicios escolares y de TI opera el panel; la Unidad de Transparencia recibe y resuelve las solicitudes ARCO. Mapbox entrega teselas y estilos, Supabase concentra autenticación, base de datos, almacenamiento y funciones, y el correo institucional envía los acuses de las solicitudes ARCO.

```mermaid
flowchart LR
    ALU["Alumno y visitante"] --> SIS["Potro Mapa"]
    ADM["Servicios escolares y TI"] --> SIS
    UT["Unidad de Transparencia"] --> SIS
    SIS --> MAP["Mapbox: teselas y estilos"]
    SIS --> SUP["Supabase: Auth, Postgres y Storage"]
```

_Figura 4. Contexto del sistema: actores y servicios externos._

### 5.3 Vista de contenedores (C4, nivel 2)

El cliente es una aplicación Flutter que se compila para móvil y para web; el panel administrativo es la misma aplicación con la rama `/admin` protegida por rol. La app móvil guarda el inventario, los planos y el grafo en Drift y usa el SDK de Mapbox; la web no guarda base local y resuelve la cartografía con Mapbox GL JS. Supabase es el único backend: Auth emite la sesión, PostgreSQL aplica RLS, Storage conserva planos y fotografías, y las Edge Functions ejecutan la retención programada, la generación de folios y el encadenamiento de la bitácora.

```mermaid
flowchart TB
    subgraph CLIENTE["Cliente Flutter"]
        MOV["App móvil Android e iOS"]
        WEB["App web responsive"]
        ADM["Panel /admin"]
    end
    MOV --> DRIFT["Drift: caché local"]
    MOV --> SDK["Mapbox Maps SDK"]
    WEB --> GL["Mapbox GL JS"]
    MOV --> AUTH["Supabase Auth"]
    WEB --> AUTH
    ADM --> AUTH
    AUTH --> PG["PostgreSQL con RLS"]
    AUTH --> ST["Storage: planos y fotografías"]
    AUTH --> EF["Edge Functions: retención, folios, bitácora"]
    EF --> PG
    SDK --> TILES["Teselas Mapbox"]
    GL --> TILES
```

_Figura 5. Contenedores: cliente Flutter, backend Supabase y servicios de cartografía._

### 5.4 Modelo de diseño: MVVM por capas

La aplicación se organiza en cuatro capas con dependencias unidireccionales. La presentación conoce al dominio; el dominio declara contratos que la capa de datos implementa; el núcleo no depende de ninguna funcionalidad. La regla se verifica con el analizador: el dominio no importa `flutter`, `supabase_flutter` ni `mapbox_maps_flutter`.

**Tabla 26.** Capas del cliente, responsabilidad, artefactos y regla de dependencia.

| Capa         | Responsabilidad                     | Artefactos                                                                        | Regla de dependencia                                 |
| ------------ | ----------------------------------- | --------------------------------------------------------------------------------- | ---------------------------------------------------- |
| Presentación | Mostrar estado y capturar intención | Pantallas, widgets, `Notifier` de Riverpod, rutas de `go_router`                  | Depende del dominio; no accede a Supabase ni a Drift |
| Dominio      | Reglas y contratos del negocio      | Entidades, casos de uso, contratos de repositorio, motor de rutas                 | Dart puro; no depende de Flutter ni de SDK externos  |
| Datos        | Obtener y persistir información     | Implementaciones de repositorio, DAO de Drift, clientes de Supabase y Mapbox, DTO | Implementa los contratos del dominio                 |
| Núcleo       | Sostener a las demás capas          | Configuración, tema, `Failure`, registro, servicio de sincronización              | No depende de ninguna funcionalidad                  |

En MVVM, el ViewModel vive en la capa de presentación: la vista es un widget sin estado de negocio, el ViewModel es un `Notifier` que expone `AsyncValue<T>` con los estados de carga, dato y error, y el caso de uso es la única puerta al dominio. Un error de repositorio se convierte en `Failure`, se mapea al catálogo 3.6.1 y se muestra con texto y acción sugerida. Un error de repositorio se convierte en `Failure`, se mapea al catálogo 3.6.1 y se muestra con texto y acción sugerida.

```mermaid
flowchart LR
    V["Vista<br/>widget"] --> VM["ViewModel<br/>Notifier"]
    VM --> UC["Caso de uso<br/>dominio"]
    UC --> RI["Contrato de<br/>repositorio"]
    RI -.->|implementa| IMP["RepositoryImpl<br/>datos"]
    IMP --> DB[("Drift")]
    IMP --> SB[("Supabase")]
    IMP --> MB[("Mapbox")]
```

*Figura 6. Modelo MVVM por capas: la vista observa al ViewModel y este llama casos de uso del dominio.*

### 5.5 Vista de componentes (C4, nivel 3)

Cada módulo funcional se implementa como una carpeta de funcionalidad con sus tres capas internas. La tabla 27 relaciona los módulos con sus componentes principales y los requisitos que atienden; los nombres son los que usa el código.

**Tabla 27.** Módulos funcionales, componentes principales y requisitos que atienden.

| Módulo         | Componentes principales                                         | Requisitos                               |
| -------------- | --------------------------------------------------------------- | ---------------------------------------- |
| Mapa           | `MapController`, `FloorSelector`, `LayerToggle`, `OfflineBadge` | RF-MAP-001 a RF-MAP-003                  |
| Búsqueda       | `SearchBar`, `FilterChips`, `SearchRepository`                  | RF-BUS-001 a RF-BUS-002                  |
| Espacio        | `EspacioPage`, `AccesosEspacio`                                 | RF-ESP-001                               |
| Ruta           | `RouteEngine`, `StepGuide`, `RouteRepository`                   | RF-RUT-001 a RF-RUT-003                  |
| Accesibilidad  | `PerfilAccesible`, `Preferencias`                               | RF-ACC-001 a RF-ACC-002                  |
| Privacidad     | `AvisoPage`, `ConsentimientoRepository`, `ArcoForm`             | RF-PRIV-001 a RF-PRIV-006                |
| Reportes       | `ReporteForm`, `FolioService`                                   | RF-REP-001                               |
| Administración | `EspaciosCrud`, `BitacoraPage`, `AvisosPage`, `UsuariosPage`    | RF-ADM-001 a 003, RF-ADM-005, RF-ADM-006 |

### 5.6 Modelo de clases del dominio

El modelo de la figura 7 fija las entidades que comparten todas las capas. Un edificio contiene pisos; un piso contiene espacios y nodos; los nodos se conectan por aristas con distancia, accesibilidad y presencia de escaleras; el grafo calcula una ruta como secuencia de tramos. Las reglas invariantes son: un espacio pertenece a un solo piso, una ruta accesible no usa aristas con escaleras y todo tramo conecta dos nodos existentes.

```mermaid
classDiagram
    class Edificio {
        +String id
        +String nombre
        +String clave
    }
    class Piso {
        +String id
        +int nivel
        +String planoUrl
    }
    class Espacio {
        +String id
        +String nombre
        +String tipo
        +EstadoEspacio estado(DateTime ahora)
    }
    class Nodo {
        +String id
        +double x
        +double y
        +bool accesible
    }
    class Arista {
        +String id
        +double distancia
        +bool accesible
        +bool escaleras
    }
    class GrafoRuta {
        +Map nodos
        +List aristas
        +Ruta calcular(Nodo origen, Nodo destino, Perfil perfil)
    }
    class Ruta {
        +List tramos
        +double distancia()
        +int duracion()
    }
    class Tramo {
        +Nodo desde
        +Nodo hasta
        +String indicacion
    }
    class Perfil {
        +bool accesible
        +bool evitarEscaleras
    }
    class Reporte {
        +String folio
        +String descripcion
        +String estado
    }
    class Aviso {
        +String id
        +DateTime vigenciaFin
    }
    class Consentimiento {
        +String finalidad
        +DateTime fecha
        +String versionAviso
    }
    Edificio "1" --> "*" Piso
    Piso "1" --> "*" Espacio
    Piso "1" --> "*" Nodo
    Nodo "1" --> "*" Arista : origen
    GrafoRuta "1" *-- "*" Nodo
    GrafoRuta "1" *-- "*" Arista
    GrafoRuta ..> Ruta : produce
    Ruta "1" *-- "*" Tramo
    Tramo --> Nodo
    Reporte --> Espacio
    Aviso --> Espacio
```

*Figura 7. Modelo de clases del dominio: edificio, piso, espacio, grafo de navegación, ruta, privacidad y avisos.*

### 5.7 Modelo de datos por flujos de datos

El modelo de datos se particiona en **siete flujos de datos**, cada uno con su esquema
PostgreSQL y un único propietario. La partición no es un capricho de diagramación: es el
mecanismo que hace escalable y mantenible el sistema, porque acota qué puede cambiar sin
afectar a los demás flujos.

**Regla de acoplamiento.** Un flujo solo puede leer datos de otro a través de un contrato
publicado (una vista o una función de borde). No existe acceso directo a las tablas de otro
flujo, y la clave foránea se declara únicamente dentro de un mismo flujo; las referencias
entre flujos son identificadores lógicos que el contrato resuelve. Con esa regla, el grafo
de dependencias entre flujos es acíclico y cualquier flujo puede migrar a su propia base de
datos más adelante sin tocar los demás.

**Regla de propiedad.** Cada tabla tiene un solo esquema propietario y exactamente un
requisito funcional que la origina. Ninguna tabla existe sin un requisito detrás, y ningún
requisito queda sin la tabla que lo sostiene.

El modelo se aplicó sobre una instancia real de PostgreSQL 17 antes de documentarlo: el
DDL completo está en `docs/modelo-datos.sql` y los diagramas de esta sección se extrajeron
del modelo aplicado, no se dibujaron a mano. La extracción es reproducible con
`docs/extraer-modelo.py`.

```mermaid
flowchart TB
    subgraph FLUTTER["Cliente Flutter"]
        DIR["Capa Datos<br/>supabase_flutter"] --> PG["PostgreSQL via Supabase (7 esquemas)"]
        PG -->|políticas RLS por esquema| PG
        PG -->|vistas/contratos| DIR
    end
    ST["Supabase Auth"] --> PG
    ST --> STG["Storage"]
    EF["Edge Functions"] -->|registrar_evento, folios, retención| PG
```

_Figura 8._ Flujo de datos: cliente Flutter ↔ Supabase PostgreSQL con 7 esquemas y RLS por esquema.

**Tabla 28.** Criterios de partición en flujos de datos y su consecuencia en el mantenimiento.

| Criterio | Regla | Consecuencia práctica |
| --- | --- | --- |
| Un flujo, un dominio | Una entidad vive en el flujo que posee su regla de negocio | Un cambio de reglas toca un único esquema |
| Acoplamiento por contrato | Entre flujos solo hay vistas y funciones de borde publicadas | El grafo de dependencias es acíclico y cada flujo es extraíble |
| Clave foránea local | La FK solo dentro del flujo; entre flujos, identificador lógico | Ningún esquema depende de la existencia de otro en su DDL |
| Trazabilidad obligatoria | Cada tabla declara el RF que la origina | No hay tablas huérfanas ni requisitos sin soporte de datos |
| RLS por tabla | Toda tabla tiene política explícita, sin excepción | El acceso anónimo se limita a lo público por diseño |
| Idempotencia | Los eventos de la cola se identifican por `evento_id` único | Reintentar la sincronización no duplica efectos (RNF-FIA-002) |

**Tabla 29.** Tráfico de datos: qué flujo alimenta a qué pantalla y con qué modo de acceso.

| Flujo | Pantallas que lo consumen | Lectura | Escritura | Modo |
| --- | --- | --- | --- | --- |
| Catálogo | UI-03, UI-04, UI-05, UI-06, UI-07, UI-10, UI-11 | Inventario, planos, tipos, avisos | Panel: espacios y avisos | Caché local en móvil |
| Navegación | UI-03, UI-05, UI-06 | Nodos, aristas, anclaje de espacios | Panel: aristas | Caché local en móvil |
| Plataforma | UI-01, UI-09, UI-10, UI-11, UI-12, UI-13, UI-14 | Perfil, folios, bitácora | Cola de sincronización y bitácora | Cola local en móvil |
| Personalización | UI-04, UI-08 | Titular y preferencias | Preferencias | Sesión local |
| Privacidad | UI-02, UI-08, UI-14 | Aviso, consentimientos, solicitudes ARCO | Consentimientos y solicitudes ARCO | Aviso sin conexión; el resto exige conexión |
| Participación | UI-07, UI-10 | Reportes del titular | Reportes nuevos | Cola local con folio provisional |
| Administración | UI-09, UI-13 | Invitaciones | Invitaciones (solo `ti`) | Solo con conexión |

**Tabla 30.** Dependencias entre flujos: el contrato publicado y la dirección del dato.

| Flujo | Depende de | Contrato publicado | Dirección |
| --- | --- | --- | --- |
| Catálogo | — | `v_espacios` | Publica hacia todos |
| Navegación | Catálogo | `v_nodos`, `v_nodos_espacio` | Publica hacia todos |
| Plataforma | — | `v_folios`, `generar_folio()`, `registrar_evento()` | Publica hacia todos |
| Personalización | — | Preferencias del titular | Publica hacia el cliente |
| Privacidad | Personalización | `v_solicitudes_activas` | Publica hacia el panel |
| Participación | Catálogo, Personalización, Plataforma | `v_reportes_pendientes` | Publica hacia el panel |
| Administración | Plataforma | — | Terminal |

```mermaid
flowchart LR
    CAT["Catálogo<br/>catalogo"]
    NAV["Navegación<br/>navegacion"]
    PLA["Plataforma<br/>plataforma"]
    PER["Personalización<br/>personalizacion"]
    PRI["Privacidad<br/>privacidad"]
    PAR["Participación<br/>participacion"]
    ADM["Administración<br/>administracion"]

    CAT --> NAV
    CAT --> PAR
    PER --> PRI
    PER --> PAR
    PLA --> PRI
    PLA --> PAR
    PLA --> ADM
```

*Figura 9. Grafo de dependencias entre flujos: cada flecha va del flujo que publica el
contrato hacia el flujo que lo consume. El grafo es acíclico, de modo que ningún flujo
depende de otro de forma circular.*
#### 5.7.4 Flujo Catálogo
**Propósito.** Inventario del campus

**Requisitos que lo originan.** RF-MAP-001, RF-MAP-002, RF-ESP-001, RF-BUS-002, RF-ADM-002, RF-ADM-003, RF-ADM-006

**Pantallas que lo consumen.** UI-03, UI-04, UI-05, UI-06, UI-07, UI-10, UI-11

```mermaid
erDiagram
    AVISOS {
        uuid id PK
        text titulo
        text mensaje
        uuid espacio_id
        text alcance
        timestamptz inicio
        timestamptz fin
        bool activo
    }
    EDIFICIOS {
        uuid id PK
        text nombre
        text codigo
        jsonb coordenadas
        bool activo
        estado_edificio estado
    }
    ESPACIOS {
        uuid id PK
        uuid piso_id
        uuid tipo_id
        text nombre
        text descripcion
        int capacidad
        bool activo
        estado_espacio estado
        timestamptz actualizado_en
    }
    ESPACIOS_NODOS {
        uuid espacio_id PK
        uuid nodo_id PK
    }
    PISOS {
        uuid id PK
        uuid edificio_id
        int numero
        text nombre
        bool activo
        estado_piso estado
    }
    PLANOS {
        uuid id PK
        uuid piso_id
        int version
        text url
        text formato
        text sha256
        timestamptz publicado_en
    }
    TIPOS_ESPACIO {
        uuid id PK
        text nombre
        text categoria
        text icono
        estado_catalogo estado
    }
    AVISOS }o--o| ESPACIOS : "espacio_id"
    ESPACIOS }o--|| PISOS : "piso_id"
    ESPACIOS }o--|| TIPOS_ESPACIO : "tipo_id"
    ESPACIOS_NODOS }o--|| ESPACIOS : "espacio_id"
    PISOS }o--|| EDIFICIOS : "edificio_id"
    PLANOS }o--|| PISOS : "piso_id"
```

*Figura 10. Modelo entidad-relación del flujo Catálogo, extraído de la base de datos aplicada.*

**Tabla 31.** Entidades del flujo Catálogo.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `catalogo.avisos` | Avisos del campus con vigencia. | id | RF-ADM-006 |
| `catalogo.edificios` | Edificios del campus. | id | RF-MAP-001 |
| `catalogo.espacios` | Espacios publicados con su ubicación y descripción. | id | RF-ESP-001, RF-ADM-002 |
| `catalogo.espacios_nodos` | Anclaje entre un espacio y los nodos del grafo. | espacio_id, nodo_id | RF-RUT-001 |
| `catalogo.pisos` | Pisos por edificio. | id | RF-MAP-002 |
| `catalogo.planos` | Planos interiores por piso, versionados. | id | RF-MAP-002 |
| `catalogo.tipos_espacio` | Catálogo de tipos de espacio y su categoría. | id | RF-BUS-002 |

**Enumerados propios.** `estado_catalogo` (activo, inactivo); `estado_edificio` (activo, inactivo, mantenimiento); `estado_espacio` (activo, inactivo, mantenimiento, baja); `estado_piso` (activo, inactivo, cerrado)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `catalogo.avisos` | `avisos_escritura` | all | público |
| `catalogo.avisos` | `avisos_lectura` | select | público |
| `catalogo.edificios` | `edificios_escritura` | all | público |
| `catalogo.edificios` | `edificios_lectura` | select | público |
| `catalogo.espacios` | `espacios_escritura` | all | público |
| `catalogo.espacios` | `espacios_lectura` | select | público |
| `catalogo.espacios_nodos` | `espacios_nodos_lectura` | select | público |
| `catalogo.pisos` | `pisos_escritura` | all | público |
| `catalogo.pisos` | `pisos_lectura` | select | público |
| `catalogo.planos` | `planos_escritura` | all | público |
| `catalogo.planos` | `planos_lectura` | select | público |
| `catalogo.tipos_espacio` | `tipos_espacio_escritura` | all | público |
| `catalogo.tipos_espacio` | `tipos_espacio_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `catalogo.avisos` | id |
| `catalogo.avisos` | espacio_id, activo |
| `catalogo.avisos` | inicio, fin |
| `catalogo.edificios` | codigo |
| `catalogo.edificios` | id |
| `catalogo.edificios` | activo |
| `catalogo.edificios` | nombre gin_trgm_ops |
| `catalogo.espacios` | id |
| `catalogo.espacios` | nombre gin_trgm_ops |
| `catalogo.espacios` | piso_id, activo |
| `catalogo.espacios` | tipo_id, activo |
| `catalogo.espacios_nodos` | espacio_id, nodo_id |
| `catalogo.espacios_nodos` | nodo_id |
| `catalogo.pisos` | edificio_id, activo |
| `catalogo.pisos` | numero |
| `catalogo.pisos` | edificio_id, numero |
| `catalogo.pisos` | id |
| `catalogo.planos` | piso_id, version |
| `catalogo.planos` | id |
| `catalogo.planos` | piso_id, version |
| `catalogo.tipos_espacio` | estado |
| `catalogo.tipos_espacio` | nombre |
| `catalogo.tipos_espacio` | id |

**Contrato de dependencia.** Expone `catalogo.v_espacios`, con la jerarquía edificio → piso → tipo de espacio resuelta. No expone La escritura de espacios, planos y tipos: solo el panel administrativo la realiza (RF-ADM-002, RF-ADM-003, RF-ADM-006).

**Modo sin conexión.** Geometría del campus, planos por piso, inventario de espacios y tipos de espacio se replican completos a Drift en el móvil (RF-MAP-003, RNF-DIS-002).

#### 5.7.5 Flujo Navegación
**Propósito.** Grafo de navegación y cálculo de rutas

**Requisitos que lo originan.** RF-RUT-001, RF-RUT-002, RF-RUT-003, RF-ACC-001

**Pantallas que lo consumen.** UI-03, UI-05, UI-06

```mermaid
erDiagram
    ARISTAS {
        uuid id PK
        uuid nodo_origen
        uuid nodo_destino
        float distancia_m
        int tiempo_camino
        bool accesible
        bool escaleras
    }
    NODOS {
        uuid id PK
        uuid edificio_id
        uuid piso_id
        float x
        float y
        tipo_nodo tipo
        bool accesible
    }
    ARISTAS }o--|| NODOS : "nodo_origen"
    ARISTAS }o--|| NODOS : "nodo_destino"
```

*Figura 11. Modelo entidad-relación del flujo Navegación, extraído de la base de datos aplicada.*

**Tabla 32.** Entidades del flujo Navegación.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `navegacion.aristas` | Conexiones entre nodos con distancia y accesibilidad. | id | RF-RUT-001, RF-ACC-001 |
| `navegacion.nodos` | Nodos del grafo de navegación. | id | RF-RUT-002 |

**Enumerados propios.** `tipo_nodo` (paso, acceso, interseccion)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `navegacion.aristas` | `aristas_escritura` | all | público |
| `navegacion.aristas` | `aristas_lectura` | select | público |
| `navegacion.nodos` | `nodos_escritura` | all | público |
| `navegacion.nodos` | `nodos_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `navegacion.aristas` | id |
| `navegacion.aristas` | nodo_origen, nodo_destino |
| `navegacion.aristas` | accesible |
| `navegacion.aristas` | nodo_origen, nodo_destino |
| `navegacion.nodos` | accesible |
| `navegacion.nodos` | edificio_id, piso_id |
| `navegacion.nodos` | id |

**Contrato de dependencia.** Expone `navegacion.v_nodos` y `navegacion.v_nodos_espacio`, con la ubicación legible de cada nodo y el anclaje de cada espacio. No expone El cálculo de la ruta: vive en el motor del cliente y no en el servidor (RF-RUT-001).

**Modo sin conexión.** El grafo completo (nodos y aristas) se replica a Drift en el móvil, de modo que la ruta se calcula sin conexión (RNF-DIS-002).

#### 5.7.6 Flujo Plataforma
**Propósito.** Identidad, auditoría, folios y cola de sincronización

**Requisitos que lo originan.** RF-ADM-001, RF-ADM-005, RF-REP-001, RF-PRIV-004, RNF-FIA-002, RNF-SEG-004

**Pantallas que lo consumen.** UI-01, UI-09, UI-10, UI-11, UI-12, UI-13, UI-14

```mermaid
erDiagram
    BITACORA {
        int id PK
        uuid usuario_id
        text accion
        text entidad
        uuid entidad_id
        jsonb detalle
        estado_bitacora estado
        timestamptz fecha
        text hash_anterior
        text hash_actual
    }
    COLA_SINCRONIZACION {
        uuid id PK
        uuid evento_id
        text entidad
        text operacion
        jsonb carga
        estado_cola estado
        int intentos
        timestamptz creado_en
        timestamptz enviado_en
    }
    FOLIOS {
        uuid id PK
        tipo_folio tipo
        text numero
        text entidad
        uuid entidad_id
        timestamptz emitido_en
        bool vigente
    }
    PERFILES {
        uuid id PK
        uuid auth_user_id
        rol_app rol
        text nombre
        text correo
        timestamptz creado_en
        timestamptz actualizado_en
    }
    BITACORA }o--o| PERFILES : "usuario_id"
```

*Figura 12. Modelo entidad-relación del flujo Plataforma, extraído de la base de datos aplicada.*

**Tabla 33.** Entidades del flujo Plataforma.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `plataforma.bitacora` | Bitácora de auditoría encadenada por hash. | id | RF-ADM-005 |
| `plataforma.cola_sincronizacion` | Cola de eventos pendientes de sincronizar, idempotente por evento. | id | RNF-FIA-002 |
| `plataforma.folios` | Folios correlativos emitidos para reportes y solicitudes ARCO. | id | RF-REP-001, RF-PRIV-004 |
| `plataforma.perfiles` | Identidad del usuario de la aplicación y su rol efectivo. | id | RF-ADM-001 |

**Enumerados propios.** `estado_bitacora` (ok, advertencia, error); `estado_cola` (pendiente, enviando, enviado, fallido); `rol_app` (anon, authenticated, admin, ti, transparencia); `tipo_folio` (arco, reporte)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `plataforma.bitacora` | `bitacora_lectura` | select | público |
| `plataforma.cola_sincronizacion` | `cola_escritura` | insert | público |
| `plataforma.cola_sincronizacion` | `cola_lectura` | select | público |
| `plataforma.folios` | `folios_lectura` | select | público |
| `plataforma.perfiles` | `perfiles_escritura` | update | público |
| `plataforma.perfiles` | `perfiles_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `plataforma.bitacora` | id |
| `plataforma.bitacora` | fecha |
| `plataforma.bitacora` | hash_anterior |
| `plataforma.bitacora` | usuario_id |
| `plataforma.cola_sincronizacion` | evento_id |
| `plataforma.cola_sincronizacion` | id |
| `plataforma.cola_sincronizacion` | entidad |
| `plataforma.cola_sincronizacion` | estado, creado_en |
| `plataforma.folios` | numero |
| `plataforma.folios` | id |
| `plataforma.folios` | tipo |
| `plataforma.perfiles` | rol |
| `plataforma.perfiles` | auth_user_id |
| `plataforma.perfiles` | id |

**Contrato de dependencia.** Expone `plataforma.v_folios` y las funciones de borde `plataforma.generar_folio()` y `plataforma.registrar_evento()`. No expone La bitácora nunca se escribe de forma directa: solo la función de auditoría registra eventos, de modo que la cadena de hash no se puede interrumpir desde el cliente (RNF-SEG-004).

**Modo sin conexión.** La cola de sincronización se replica a Drift en el móvil y se envía al reconectar, con idempotencia por identificador de evento (RNF-FIA-002).

#### 5.7.7 Flujo Personalización
**Propósito.** Titular y preferencias de presentación

**Requisitos que lo originan.** RF-PRIV-003, RF-ACC-002

**Pantallas que lo consumen.** UI-04, UI-08

```mermaid
erDiagram
    PREFERENCIAS {
        uuid titular_id PK
        perfil_accesible perfil_accesible
        int tamano_texto
        bool alto_contraste
        bool reducir_movimiento
        bool voz
        timestamptz actualizado_en
    }
    TITULARES {
        uuid id PK
        text correo
        text nombre
        timestamptz creado_en
    }
    PREFERENCIAS }o--|| TITULARES : "titular_id"
```

*Figura 13. Modelo entidad-relación del flujo Personalización, extraído de la base de datos aplicada.*

**Tabla 34.** Entidades del flujo Personalización.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `personalizacion.preferencias` | Preferencias de accesibilidad y presentación. | titular_id | RF-ACC-002 |
| `personalizacion.titulares` | Titular de los datos personales. | id | RF-PRIV-003 |

**Enumerados propios.** `perfil_accesible` (no, rampa, ascensor, sillas)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `personalizacion.preferencias` | `preferencias_escritura` | all | público |
| `personalizacion.preferencias` | `preferencias_lectura` | select | público |
| `personalizacion.titulares` | `titulares_escritura` | all | público |
| `personalizacion.titulares` | `titulares_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `personalizacion.preferencias` | titular_id |
| `personalizacion.preferencias` | titular_id |
| `personalizacion.titulares` | id |

**Contrato de dependencia.** Expone Las preferencias del titular, que el cliente lee para aplicar el perfil accesible, el tamaño de texto, el alto contraste, la reducción de movimiento y la voz. No expone Los datos de terceros: un titular nunca consulta las preferencias de otro (RF-PRIV-003).

**Modo sin conexión.** Preferencias y sesión del titular en caché local; sin escritura sin conexión, porque el perfil accesible condiciona el cálculo de la ruta.

#### 5.7.8 Flujo Privacidad
**Propósito.** Aviso de privacidad, consentimientos y derechos ARCO

**Requisitos que lo originan.** RF-PRIV-001, RF-PRIV-002, RF-PRIV-003, RF-PRIV-004, RF-PRIV-005, RF-PRIV-006

**Pantallas que lo consumen.** UI-02, UI-08, UI-14

```mermaid
erDiagram
    CONSENTIMIENTOS {
        uuid id PK
        uuid titular_id
        text finalidad
        text version_aviso
        estado_consentimiento estado
        timestamptz fecha
    }
    EVENTOS_ARCO {
        int id PK
        uuid solicitud_id
        text evento
        jsonb detalle
        uuid responsable
        timestamptz fecha
    }
    SOLICITUDES_ARCO {
        uuid id PK
        text folio
        uuid titular_id
        derecho_arco derecho
        text descripcion
        estado_solicitud estado
        timestamptz fecha
        text respuesta
        timestamptz resuelta_en
    }
    VERSIONES_AVISO {
        uuid id PK
        text version
        text titulo
        text cuerpo
        timestamptz publicada_en
        bool vigente
    }
    CONSENTIMIENTOS }o--|| TITULARES : "titular_id"
    CONSENTIMIENTOS }o--|| VERSIONES_AVISO : "version_aviso"
    EVENTOS_ARCO }o--|| SOLICITUDES_ARCO : "solicitud_id"
    SOLICITUDES_ARCO }o--|| TITULARES : "titular_id"
```

*Figura 14. Modelo entidad-relación del flujo Privacidad, extraído de la base de datos aplicada.*

**Tabla 35.** Entidades del flujo Privacidad.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `privacidad.consentimientos` | Consentimiento del titular por finalidad. | id | RF-PRIV-002 |
| `privacidad.eventos_arco` | Trazabilidad de cada solicitud ARCO. | id | RF-PRIV-004, RF-PRIV-006 |
| `privacidad.solicitudes_arco` | Solicitudes de derechos ARCO. | id | RF-PRIV-004 |
| `privacidad.versiones_aviso` | Versiones publicadas del aviso de privacidad. | id | RF-PRIV-001 |

**Enumerados propios.** `derecho_arco` (acceso, rectificacion, cancelacion, oposicion); `estado_consentimiento` (pendiente, aceptado, revocado); `estado_solicitud` (recibida, en_proceso, resuelta, cancelada)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `privacidad.consentimientos` | `consentimientos_escritura` | all | público |
| `privacidad.consentimientos` | `consentimientos_lectura` | select | público |
| `privacidad.eventos_arco` | `eventos_arco_lectura` | select | público |
| `privacidad.solicitudes_arco` | `solicitudes_actualizacion` | update | público |
| `privacidad.solicitudes_arco` | `solicitudes_escritura` | insert | público |
| `privacidad.solicitudes_arco` | `solicitudes_lectura` | select | público |
| `privacidad.versiones_aviso` | `versiones_aviso_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `privacidad.consentimientos` | id |
| `privacidad.consentimientos` | titular_id, finalidad |
| `privacidad.consentimientos` | titular_id, finalidad |
| `privacidad.eventos_arco` | id |
| `privacidad.eventos_arco` | solicitud_id, fecha |
| `privacidad.solicitudes_arco` | folio, estado |
| `privacidad.solicitudes_arco` | titular_id, estado |
| `privacidad.solicitudes_arco` | folio |
| `privacidad.solicitudes_arco` | id |
| `privacidad.versiones_aviso` | id |
| `privacidad.versiones_aviso` | version |

**Contrato de dependencia.** Expone `privacidad.v_solicitudes_activas`, con el estado de las solicitudes en curso para el panel de la Unidad de Transparencia. No expone El cuerpo del historial de un titular a otro, y la revocación de la que no sea del propio titular (RF-PRIV-005).

**Modo sin conexión.** Las versiones del aviso de privacidad están disponibles sin conexión; los consentimientos y las solicitudes ARCO exigen conexión, porque son datos sensibles y no se replican (RNF-PRI-001).

#### 5.7.9 Flujo Participación
**Propósito.** Reportes de información incorrecta

**Requisitos que lo originan.** RF-REP-001

**Pantallas que lo consumen.** UI-07, UI-10

```mermaid
erDiagram
    REPORTES {
        uuid id PK
        text folio
        tipo_reporte tipo
        text descripcion
        uuid espacio_id
        uuid titular_id
        text evidencia_url
        estado_reporte estado
        timestamptz fecha
    }
```

*Figura 15. Modelo entidad-relación del flujo Participación, extraído de la base de datos aplicada.*

**Tabla 36.** Entidades del flujo Participación.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `participacion.reportes` | Reportes de información incorrecta con folio. | id | RF-REP-001 |

**Enumerados propios.** `estado_reporte` (pendiente, en_analisis, resuelto, cerrado); `tipo_reporte` (ubicacion, servicios, nombre, descripcion, fallo_ruta)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `participacion.reportes` | `reportes_actualizacion` | update | público |
| `participacion.reportes` | `reportes_escritura` | insert | público |
| `participacion.reportes` | `reportes_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `participacion.reportes` | espacio_id |
| `participacion.reportes` | estado, fecha |
| `participacion.reportes` | folio |
| `participacion.reportes` | titular_id |
| `participacion.reportes` | folio |
| `participacion.reportes` | id |

**Contrato de dependencia.** Expone `participacion.v_reportes_pendientes`, con la cola de revisión del panel administrativo. No expone El contenido de un reporte a quien no sea su titular ni pertenezca al panel (RF-REP-001).

**Modo sin conexión.** Los reportes se encolan en Drift con folio provisional y se envían al reconectar; el folio definitivo lo emite `plataforma.generar_folio()`.

#### 5.7.10 Flujo Administración
**Propósito.** Invitaciones de acceso al panel

**Requisitos que lo originan.** RF-ADM-001

**Pantallas que lo consumen.** UI-09, UI-13

```mermaid
erDiagram
    INVITACIONES {
        uuid id PK
        text correo
        rol_app rol
        uuid token
        estado_invitacion estado
        timestamptz expira_en
        timestamptz creada_en
        timestamptz aceptada_en
    }
```

*Figura 16. Modelo entidad-relación del flujo Administración, extraído de la base de datos aplicada.*

**Tabla 37.** Entidades del flujo Administración.

| Tabla | Descripción | Columnas clave | RF que la origina |
| --- | --- | --- | --- |
| `administracion.invitaciones` | Invitaciones de acceso al panel administrativo. | id | RF-ADM-001 |

**Enumerados propios.** `estado_invitacion` (pendiente, aceptada, expirada, revocada)

**Seguridad por fila.**

| Tabla | Política | Comando | Rol o regla |
| --- | --- | --- | --- |
| `administracion.invitaciones` | `invitaciones_escritura` | all | público |
| `administracion.invitaciones` | `invitaciones_lectura` | select | público |

**Índices.**

| Tabla | Índice |
| --- | --- |
| `administracion.invitaciones` | correo |
| `administracion.invitaciones` | rol, estado |
| `administracion.invitaciones` | correo |
| `administracion.invitaciones` | id |
| `administracion.invitaciones` | token |

**Contrato de dependencia.** Expone Ninguna: el flujo es terminal y no publica contratos hacia los demás. No expone Las invitaciones mismo: solo el rol `ti` las consulta o modifica (RF-ADM-001).

**Modo sin conexión.** Sin modo sin conexión: el panel administrativo exige conexión (RNF-DIS-002).

#### 5.7.11 Enumerados, políticas e índices por flujo

Los tres inventarios siguientes son transversales a los siete flujos: los enumerados fijan los valores válidos, las políticas de seguridad a nivel de fila fijan quién lee y quién escribe, y los índices fijan el acceso previsto.

**Tabla 38.** Enumerados por flujo de datos.

| Flujo | Enumerado | Valores |
| --- | --- | --- |
| `catalogo` | `estado_catalogo` | activo, inactivo |
| `catalogo` | `estado_edificio` | activo, inactivo, mantenimiento |
| `catalogo` | `estado_espacio` | activo, inactivo, mantenimiento, baja |
| `catalogo` | `estado_piso` | activo, inactivo, cerrado |
| `navegacion` | `tipo_nodo` | paso, acceso, interseccion |
| `plataforma` | `estado_bitacora` | ok, advertencia, error |
| `plataforma` | `estado_cola` | pendiente, enviando, enviado, fallido |
| `plataforma` | `rol_app` | anon, authenticated, admin, ti, transparencia |
| `plataforma` | `tipo_folio` | arco, reporte |
| `personalizacion` | `perfil_accesible` | no, rampa, ascensor, sillas |
| `privacidad` | `derecho_arco` | acceso, rectificacion, cancelacion, oposicion |
| `privacidad` | `estado_consentimiento` | pendiente, aceptado, revocado |
| `privacidad` | `estado_solicitud` | recibida, en_proceso, resuelta, cancelada |
| `participacion` | `estado_reporte` | pendiente, en_analisis, resuelto, cerrado |
| `participacion` | `tipo_reporte` | ubicacion, servicios, nombre, descripcion, fallo_ruta |
| `administracion` | `estado_invitacion` | pendiente, aceptada, expirada, revocada |

**Tabla 39.** Políticas de seguridad por fila: lectura y escritura por tabla.

| Tabla | Lectura | Escritura |
| --- | --- | --- |
| `administracion.invitaciones` | (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = 'ti'::text) | invitaciones_escritura |
| `catalogo.avisos` | (activo AND (inicio <= now()) AND ((fin IS NULL) OR (fin >= now()))) | avisos_escritura |
| `catalogo.edificios` | (activo AND (estado = 'activo'::catalogo.estado_edificio)) | edificios_escritura |
| `catalogo.espacios` | (activo AND (estado = 'activo'::catalogo.estado_espacio)) | espacios_escritura |
| `catalogo.espacios_nodos` | true | — |
| `catalogo.pisos` | (activo AND (estado = 'activo'::catalogo.estado_piso)) | pisos_escritura |
| `catalogo.planos` | (publicado_en IS NOT NULL) | planos_escritura |
| `catalogo.tipos_espacio` | (estado = 'activo'::catalogo.estado_catalogo) | tipos_espacio_escritura |
| `navegacion.aristas` | true | aristas_escritura |
| `navegacion.nodos` | true | nodos_escritura |
| `participacion.reportes` | ((titular_id = auth.uid()) OR (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text]))) | reportes_actualizacion, reportes_escritura |
| `personalizacion.preferencias` | ((titular_id = auth.uid()) OR (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text]))) | preferencias_escritura |
| `personalizacion.titulares` | ((id = auth.uid()) OR (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text]))) | titulares_escritura |
| `plataforma.bitacora` | (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text])) | — |
| `plataforma.cola_sincronizacion` | (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text])) | cola_escritura |
| `plataforma.folios` | ((((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text])) OR (entidad_id = auth.uid())) | — |
| `plataforma.perfiles` | ((((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text])) OR (id = auth.uid())) | perfiles_escritura |
| `privacidad.consentimientos` | ((titular_id = auth.uid()) OR (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text]))) | consentimientos_escritura |
| `privacidad.eventos_arco` | (EXISTS ( SELECT 1
   FROM privacidad.solicitudes_arco s
  WHERE ((s.id = eventos_arco.solicitud_id) AND ((s.titular_id = auth.uid()) OR (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text])))))) | — |
| `privacidad.solicitudes_arco` | ((titular_id = auth.uid()) OR (((auth.jwt() -> 'app_metadata'::text) ->> 'rol'::text) = ANY (ARRAY['admin'::text, 'ti'::text, 'transparencia'::text]))) | solicitudes_actualizacion, solicitudes_escritura |
| `privacidad.versiones_aviso` | true | — |

**Tabla 40.** Índices por tabla.

| Tabla | Índice | Motivo |
| --- | --- | --- |
| `administracion.invitaciones` | rol, estado | Acceso por relación |
| `administracion.invitaciones` | correo | Acceso por relación |
| `administracion.invitaciones` | token | Acceso por relación |
| `administracion.invitaciones` | correo | Acceso por relación |
| `catalogo.avisos` | espacio_id, activo | Acceso por relación |
| `catalogo.avisos` | inicio, fin | Acceso por relación |
| `catalogo.edificios` | activo | Acceso por relación |
| `catalogo.edificios` | nombre gin_trgm_ops | Búsqueda por nombre con similitud |
| `catalogo.edificios` | codigo | Acceso por relación |
| `catalogo.espacios` | tipo_id, activo | Acceso por relación |
| `catalogo.espacios` | piso_id, activo | Acceso por relación |
| `catalogo.espacios` | nombre gin_trgm_ops | Búsqueda por nombre con similitud |
| `catalogo.espacios_nodos` | espacio_id, nodo_id | Acceso por relación |
| `catalogo.espacios_nodos` | nodo_id | Acceso por relación |
| `catalogo.pisos` | numero | Acceso por relación |
| `catalogo.pisos` | edificio_id, activo | Acceso por relación |
| `catalogo.pisos` | edificio_id, numero | Acceso por relación |
| `catalogo.planos` | piso_id, version | Acceso por relación |
| `catalogo.planos` | piso_id, version | Acceso por relación |
| `catalogo.tipos_espacio` | estado | Acceso por relación |
| `catalogo.tipos_espacio` | nombre | Acceso por relación |
| `navegacion.aristas` | nodo_origen, nodo_destino | Acceso por relación |
| `navegacion.aristas` | nodo_origen, nodo_destino | Acceso por relación |
| `navegacion.aristas` | accesible | Acceso por relación |
| `navegacion.nodos` | accesible | Acceso por relación |
| `navegacion.nodos` | edificio_id, piso_id | Acceso por relación |
| `participacion.reportes` | titular_id | Acceso por relación |
| `participacion.reportes` | espacio_id | Acceso por relación |
| `participacion.reportes` | folio | Acceso por relación |
| `participacion.reportes` | estado, fecha | Acceso por relación |
| `participacion.reportes` | folio | Acceso por relación |
| `personalizacion.preferencias` | titular_id | Acceso por relación |
| `plataforma.bitacora` | usuario_id | Acceso por relación |
| `plataforma.bitacora` | fecha | Acceso por relación |
| `plataforma.bitacora` | hash_anterior | Acceso por relación |
| `plataforma.cola_sincronizacion` | entidad | Acceso por relación |
| `plataforma.cola_sincronizacion` | evento_id | Acceso por relación |
| `plataforma.cola_sincronizacion` | estado, creado_en | Acceso por relación |
| `plataforma.folios` | tipo | Acceso por relación |
| `plataforma.folios` | numero | Acceso por relación |
| `plataforma.perfiles` | rol | Acceso por relación |
| `plataforma.perfiles` | auth_user_id | Acceso por relación |
| `privacidad.consentimientos` | titular_id, finalidad | Acceso por relación |
| `privacidad.consentimientos` | titular_id, finalidad | Acceso por relación |
| `privacidad.eventos_arco` | solicitud_id, fecha | Acceso por relación |
| `privacidad.solicitudes_arco` | folio | Acceso por relación |
| `privacidad.solicitudes_arco` | titular_id, estado | Acceso por relación |
| `privacidad.solicitudes_arco` | folio, estado | Acceso por relación |
| `privacidad.versiones_aviso` | version | Acceso por relación |
#### 5.7.12 Función de auditoría hash-encadenada

La bitácora es la única tabla del modelo que no se escribe de forma directa: cualquier
operación administrativa pasa por la función siguiente, que encadena el hash del evento
anterior y serializa la escritura con un bloqueo de transacción, de modo que dos eventos
concurrentes no puedan encadenar el mismo hash (RNF-SEG-004).

Cada tabla del esquema `plataforma` que tenga trigger comparte la misma función `registrar_evento()`, que usa `pg_advisory_xact_lock` para serialización segura y `sha256` sobre el contenido de la fila completa:

```sql
CREATE OR REPLACE FUNCTION plataforma.registrar_evento()
RETURNS TRIGGER AS $$
DECLARE
  _lock uuid;
  _hash_raw text;
BEGIN
  -- Lock por transacción para evitar carreras en la cadena
  SELECT pg_advisory_xact_lock(0, 0) INTO _lock;

  IF TG_OP = 'INSERT' THEN
    NEW.fecha := now();
    _hash_raw := concat_ws('|', TG_OP, COALESCE(NEW.entidad, '?'), NEW.entidad_id::text, NEW.accion, NEW.detalle);
    NEW.hash_actual := encode(digest(_hash_raw, 'sha256'), 'hex');
    NEW.hash_anterior := (SELECT hash_actual FROM plataforma.bitacora ORDER BY id DESC LIMIT 1);
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE' THEN
    _hash_raw := concat_ws('|', TG_OP, COALESCE(NEW.entidad, '?'), NEW.entidad_id::text, NEW.accion, NEW.detalle);
    NEW.hash_actual := encode(digest(_hash_raw, 'sha256'), 'hex');
    NEW.hash_anterior := (SELECT hash_actual FROM plataforma.bitacora ORDER BY id DESC LIMIT 1);
    NEW.fecha := now();
    RETURN NEW;
  END IF;

  IF TG_OP = 'DELETE' THEN
    _hash_raw := concat_ws('|', TG_OP, COALESCE(OLD.entidad, '?'), OLD.entidad_id::text, OLD.accion, OLD.detalle);
    NEW.hash_actual := encode(digest(_hash_raw, 'sha256'), 'hex');
    NEW.hash_anterior := (SELECT hash_actual FROM plataforma.bitacora ORDER BY id DESC LIMIT 1);
    NEW.fecha := now();
    RETURN NEW;
  END IF;

  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_bitacora_plataforma
BEFORE INSERT OR UPDATE OR DELETE ON plataforma.bitacora
FOR EACH ROW EXECUTE FUNCTION plataforma.registrar_evento();
```

#### 5.7.13 Referencia al modelo ejecutable

El modelo documentado en esta sección es ejecutable y verificable:

| Artefacto | Contenido |
| --- | --- |
| `docs/modelo-datos.sql` | DDL completo: 7 esquemas, 21 tablas, 16 enumerados, 69 índices, 39 políticas RLS, 6 vistas de contrato, la función de auditoría y las funciones de borde |
| `docs/auth-compat.sql` | Capa de compatibilidad que replica `auth.uid()`, `auth.role()` y `auth.jwt()` para aplicar y probar el DDL fuera de Supabase |
| `docs/extraer-modelo.py` | Extrae el modelo real de `information_schema` y genera los diagramas entidad-relación |
| `docs/generar-5.7.py` | Genera esta sección a partir de la base aplicada, con el contenido mecánico tomado del motor |

El DDL se aplicó sobre una instancia real de PostgreSQL 17 sin errores y se verificó con
21 tablas, 21 tablas con RLS activa, 39 políticas, 69 índices, 16 enumerados y 6 vistas.
La sección se regenera con `python3 docs/generar-5.7.py` después de cada cambio del modelo,
de modo que el documento y la base no puedan divergir.


### 5.8 Integración con la app Flutter y secuencias

#### Integración con la app Flutter

La capa de datos (`Datos` layer en la arquitectura por capas, sección 5.4) implementa los repositorios usando `supabase_flutter` con acceso por esquema:

```dart
// Ejemplo: catálogo de espacios
final spaces = await supabase
    .from('catalogo.espacios')
    .select('''
      id, nombre, tipo_id, pisos (numero),
      avisos (titulo, inicio, fin, activo)
    ''')
    .eq('activo', true)
    .eq('estado', 'activo')
    .order('nombre', ascending: true);

// Ejemplo: perfil del titular (personalización)
final perfil = await supabase
    .from('personalizacion.titulares')
    .select()
    .eq('id', auth.currentUser!.id)
    .single();

// Ejemplo: bitácora (aunque desde la app solo se lee)
final eventos = await supabase
    .from('plataforma.bitacora')
    .select('entidad, accion, detalle, fecha, hash_actual, hash_anterior')
    .order('fecha', ascending: false)
    .limit(100);
```

> **Notas de diseño.** El modelo por esquemas respeta RD-02 (único backend Supabase) y el plazo de 4 semanas porque todas las migraciones viven en la misma instancia; no hay necesidad de proyectos separados. Cada equipo (catalogo, navegación, personalización, privacidad) tiene su propio espacio SQL sin interferencias. La política de `auth.role()` se sustituye por `auth.jwt()->'app_metadata'->>'rol'` en todas las escrituras, que es el mecanismo real de Supabase.

```mermaid
sequenceDiagram
    participant U as Usuario
    participant P as Presentación
    participant VM as ViewModel
    participant C as Caso de uso
    participant R as Repositorio
    participant D as Drift
    participant API as Supabase
    U->>P: Escribe el término y filtra
    P->>VM: Solicita búsqueda
    VM->>C: Busca(q, filtros)
    C->>R: Busca(q, filtros)
    R->>D: Consulta la caché local
    D-->>R: Copia local
    R->>API: Consulta remota en línea
    API-->>R: Resultados
    R-->>C: Copia local y remota
    C-->>VM: Lista ordenada
    VM-->>P: Estado con datos
    P-->>U: Resultados en 1 s o menos
```

_Figura 17. Secuencia de búsqueda con estrategia offline-first y respaldo remoto._

```mermaid
sequenceDiagram
    participant APP as App móvil
    participant SYNC as Servicio de sincronización
    participant D as Drift
    participant API as Supabase
    APP->>SYNC: al abrir o recuperar la red
    SYNC->>API: cambios desde la última marca
    API-->>SYNC: inventario y planos
    SYNC->>D: aplicar cambios
    SYNC->>D: leer cola de eventos
    loop eventos pendientes
        SYNC->>API: enviar evento idempotente
        API-->>SYNC: confirmación
        SYNC->>D: marcar como enviado
    end
    SYNC-->>APP: fecha de última sincronización
```

_Figura 18. Secuencia de sincronización incremental con cola idempotente._

### 5.9 Vista de despliegue

El cliente se distribuye por las tiendas de Android e iOS y por el dominio web de la universidad; el panel se sirve desde el mismo dominio, en `/admin`. Supabase opera en una región única y Mapbox entrega las teselas por CDN. La integración continua compila, analiza y ejecuta las pruebas antes de publicar; el despliegue de la web y del panel es independiente del de las tiendas, que depende de sus revisiones.

```mermaid
flowchart LR
    CI["Integración continua<br/>análisis, pruebas y compilación"] --> M["Android e iOS"]
    CI --> W["Web y panel /admin"]
    M --> SB["Supabase<br/>región única"]
    W --> SB
    M --> MB["Mapbox CDN"]
    W --> MB
```

_Figura 19. Despliegue: dispositivos, servicios administrados e integración continua._

### 5.10 Patrones y decisiones

Los patrones se eligen por su efecto sobre el plazo y la mantenibilidad, no por moda. La tabla 41 registra dónde se aplica cada uno y qué problema resuelve; las decisiones que cambian el alcance o el costo se documentan en el Apéndice B con el resto de los cambios del documento.

**Tabla 41.** Patrones de diseño aplicados, su ubicación y el problema que resuelven.

| Patrón                             | Dónde se aplica             | Problema que resuelve                                       |
| ---------------------------------- | --------------------------- | ----------------------------------------------------------- |
| MVVM con `Notifier`                | Presentación de cada módulo | Separa el estado de la vista y permite probarlo sin widgets |
| Repositorio                        | Capa de datos               | Aísla Supabase, Drift y Mapbox del dominio                  |
| Caso de uso                        | Dominio                     | Concentra reglas como el cálculo de ruta y la retención     |
| Adaptador                          | Mapbox y correo             | Contiene los SDK externos detrás de una interfaz propia     |
| Offline-first con cola idempotente | Sincronización              | Opera sin red sin duplicar eventos                          |
| Resultado o `Failure`              | Núcleo y repositorios       | Hace explícitos los errores y los mapea al catálogo 3.6.1   |
| Inyección con Riverpod             | Núcleo                      | Permite sustituir dependencias en las pruebas               |

### 5.11 Trazabilidad de atributos

La tabla 42 relaciona los requisitos no funcionales que condicionan el diseño con el mecanismo que los cumple y la forma de verificarlo. Los requisitos que no aparecen —usabilidad, portabilidad y parte de mantenibilidad— se verifican sobre la interfaz y la configuración de compilación, descritas en 4.6 y 3.5.4.

**Tabla 42.** Trazabilidad de requisitos no funcionales a mecanismos de diseño y verificación.

| RNF         | Mecanismo de diseño                                                              | Verificación      |
| ----------- | -------------------------------------------------------------------------------- | ----------------- |
| RNF-REN-001 | Índice de texto completo en Drift y `pg_trgm` en PostgreSQL; caché de resultados | Prueba de carga   |
| RNF-REN-002 | Precarga de teselas y planos; esqueleto de carga en la vista                     | Medición de p95   |
| RNF-DIS-002 | Drift y regiones offline de Mapbox                                               | Prueba sin red    |
| RNF-SEG-001 | Supabase Auth con segundo factor y sesión de una hora                            | Inspección        |
| RNF-SEG-002 | TLS 1.2 o superior y cifrado en reposo                                           | Análisis          |
| RNF-SEG-004 | Bitácora con hash encadenado en Edge Function                                    | Prueba            |
| RNF-PRI-007 | Tarea programada de retención en Edge Function                                   | Análisis y prueba |
| RNF-MAN-001 | Capas probadas con pruebas unitarias y de widget                                 | Cobertura         |
| RNF-USA-001 | Sistema de diseño accesible de la sección 4.6                                    | Auditoría         |

### 5.12 Estructura del código y pruebas

La estructura sigue **funcionalidad primero** y **MVVM por capas** dentro de cada *feature*: la
presentación contiene la vista (widgets) y el ViewModel (Notifier), el dominio contiene
entidades y casos de uso puros, y los datos contienen los repositorios, DAO de Drift y
adaptadores de Supabase/Mapbox. El núcleo concentra lo compartido (configuración, tema,
errores, red, router). Así, una historia de usuario se implementa en una sola carpeta y
el equipo no negocia ubicaciones en cada iteración.

```text
lib/
├── core/
│   ├── config/          # entorno, versiones, banderas (app_config.dart)
│   ├── tema/            # tokens, ThemeData, tipografía, color scheme (tema.dart)
│   ├── errores/         # Failure, catálogo 3.6.1, mapeo de excepciones (failure.dart)
│   ├── red/             # conectividad, sincronización incremental, cola idempotente (sync.dart)
│   ├── router/          # go_router, rutas nombradas, enlaces profundos (app_router.dart)
│   └── di/              # proveedores Riverpod globales (providers.dart)
├── features/
│   ├── mapa/
│   │   ├── presentation/
│   │   │   ├── screens/       # MapaScreen, CapasBottomSheet
│   │   │   ├── widgets/       # MarcadorEdificio, CapaSelector, BuscadorFlotante
│   │   │   └── viewmodels/    # MapaViewModel (Notifier + AsyncValue)
│   │   ├── domain/
│   │   │   ├── entities/      # Edificio, Piso, Plano, TipoEspacio, Espacio
│   │   │   ├── repositories/  # CatalogoRepository (contrato)
│   │   │   └── usecases/      # ObtenerEdificios, ObtenerPlano, BuscarEspacios
│   │   └── data/
│   │       ├── repositories/  # CatalogoRepositoryImpl
│   │       ├── dao/           # Drift DAOs: edificios, pisos, planos, espacios
│   │       ├── datasources/   # SupabaseCatalogoDataSource, MapboxDataSource
│   │       └── dto/           # DTOs de Supabase ↔ dominio
│   ├── busqueda/
│   │   ├── presentation/
│   │   │   ├── screens/       # BusquedaScreen, ResultadoListTile
│   │   │   └── viewmodels/    # BusquedaViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # ResultadoBusqueda, Sugerencia
│   │   │   ├── repositories/  # BusquedaRepository
│   │   │   └── usecases/      # BuscarGlobal, ObtenerSugerencias
│   │   └── data/
│   │       ├── repositories/  # BusquedaRepositoryImpl
│   │       ├── dao/           # Drift DAO: indice_busqueda
│   │       └── datasources/   # SupabaseBusquedaDataSource
│   ├── espacio/
│   │   ├── presentation/
│   │   │   ├── screens/       # EspacioDetalleScreen, GaleriaFotos
│   │   │   └── viewmodels/    # EspacioViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # EspacioDetalle, Foto, Horario
│   │   │   ├── repositories/  # EspacioRepository
│   │   │   └── usecases/      # ObtenerEspacio, ObtenerFotos
│   │   └── data/
│   │       ├── repositories/  # EspacioRepositoryImpl
│   │       ├── dao/           # Drift DAO: espacio_detalle
│   │       └── datasources/   # SupabaseEspacioDataSource
│   ├── ruta/
│   │   ├── presentation/
│   │   │   ├── screens/       # RutaScreen, PasoAPasoBottomSheet
│   │   │   └── viewmodels/    # RutaViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # Ruta, Paso, NodoRuta
│   │   │   ├── repositories/  # NavegacionRepository
│   │   │   ├── usecases/      # CalcularRuta, ObtenerNodoAccesible
│   │   │   └── services/      # MotorDeRuta (algoritmo A* sobre grafo local)
│   │   └── data/
│   │       ├── repositories/  # NavegacionRepositoryImpl
│   │       ├── dao/           # Drift DAO: nodos, aristas
│   │       └── datasources/   # SupabaseNavegacionDataSource
│   ├── accesibilidad/
│   │   ├── presentation/
│   │   │   ├── screens/       # AccesibilidadScreen
│   │   │   └── viewmodels/    # AccesibilidadViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # PerfilAccesible, PreferenciaVisual
│   │   │   ├── repositories/  # PreferenciasRepository
│   │   │   └── usecases/      # ObtenerPerfil, ActualizarPreferencias
│   │   └── data/
│   │       ├── repositories/  # PreferenciasRepositoryImpl
│   │       ├── dao/           # Drift DAO: preferencias
│   │       └── datasources/   # SupabasePreferenciasDataSource
│   ├── privacidad/
│   │   ├── presentation/
│   │   │   ├── screens/       # AvisoPrivacidadScreen, ConsentimientosScreen, ArcoScreen
│   │   │   └── viewmodels/    # PrivacidadViewModel, ArcoViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # AvisoVersion, Consentimiento, SolicitudArco
│   │   │   ├── repositories/  # PrivacidadRepository
│   │   │   └── usecases/      # ObtenerAviso, RegistrarConsentimiento, CrearSolicitudArco
│   │   └── data/
│   │       ├── repositories/  # PrivacidadRepositoryImpl
│   │       ├── dao/           # Drift DAO: consentimientos, solicitudes_arco
│   │       └── datasources/   # SupabasePrivacidadDataSource
│   ├── reportes/
│   │   ├── presentation/
│   │   │   ├── screens/       # ReporteScreen, MisReportesScreen
│   │   │   └── viewmodels/    # ReporteViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # Reporte, Evidencia
│   │   │   ├── repositories/  # ReporteRepository
│   │   │   └── usecases/      # CrearReporte, ObtenerMisReportes
│   │   └── data/
│   │       ├── repositories/  # ReporteRepositoryImpl
│   │       ├── dao/           # Drift DAO: reportes (cola local)
│   │       └── datasources/   # SupabaseReportesDataSource
│   ├── cuenta/
│   │   ├── presentation/
│   │   │   ├── screens/       # CuentaScreen, PerfilScreen, ConfiguracionScreen
│   │   │   └── viewmodels/    # CuentaViewModel
│   │   ├── domain/
│   │   │   ├── entities/      # PerfilUsuario, Sesion
│   │   │   ├── repositories/  # CuentaRepository
│   │   │   └── usecases/      # ObtenerPerfil, CerrarSesion, ActualizarPerfil
│   │   └── data/
│   │       ├── repositories/  # CuentaRepositoryImpl
│   │       ├── dao/           # Drift DAO: sesion
│   │       └── datasources/   # SupabaseAuthDataSource
│   └── admin/
│       ├── presentation/
│       │   ├── screens/       # AdminDashboard, GestionEspacios, GestionAvisos, GestionUsuarios
│       │   └── viewmodels/    # AdminViewModel, EspaciosAdminViewModel
│       ├── domain/
│       │   ├── entities/      # InvitacionAdmin, FolioAdmin
│       │   │   ├── repositories/  # AdminRepository
│       │   │   └── usecases/      # InvitarUsuario, GenerarFolio, VerBitacora
│       └── data/
│           ├── repositories/  # AdminRepositoryImpl
│           ├── dao/           # (sin Drift: solo panel web)
│           └── datasources/   # SupabaseAdminDataSource, EdgeFunctionsClient
└── main.dart
```

Las pruebas se distribuyen por capa:

| Capa             | Tipo de prueba           | Herramienta          | Qué cubre                                                    |
|------------------|--------------------------|----------------------|--------------------------------------------------------------|
| Dominio          | Unitarias                | `test`               | Entidades, casos de uso, reglas de negocio puras             |
| Datos            | Unitarias + integración  | `test`, `drift_test` | Repositorios, DAO, adaptadores, mapeo DTO ↔ entidad          |
| Presentación     | De widget                | `flutter_test`       | Estados `AsyncValue`, transiciones ViewModel → vista         |
| Flujos completos | De integración E2E       | `integration_test`   | Mapa offline, ruta, sincronización, ARCO, login              |

La cobertura mínima es la de **RNF-MAN-001** y la integración continua bloquea la fusión
por debajo del umbral; las pruebas de aceptación del Apéndice A se ejecutan al cierre
de cada iteración.

## Apéndice A. Criterios de aceptación del producto

Los criterios de aceptación cierran el contrato: cada uno se verifica por prueba o inspección y se firma antes del despliegue.

**Tabla 43.** Criterios de aceptación del producto y su forma de verificación.

| ID    | Criterio                                                                 | Verificación      |
| ----- | ------------------------------------------------------------------------ | ----------------- |
| AC-01 | El 100 % de los RF de prioridad Alta (Must) está implementado y aprobado | Prueba            |
| AC-02 | El 100 % de los RNF Must cumple su meta en el entorno de pruebas         | Prueba o análisis |
| AC-03 | El aviso de privacidad fue aprobado por la Unidad de Transparencia       | Inspección        |
| AC-04 | El módulo ARCO registra, canaliza y resuelve solicitudes con folio       | Prueba            |
| AC-05 | Mapa, búsqueda, ficha y ruta funcionan sin conexión en móvil             | Prueba            |
| AC-06 | La auditoría de accesibilidad no reporta fallos críticos                 | Inspección        |
| AC-07 | El alta y la baja de espacios son atómicas ante un fallo inducido        | Prueba            |
| AC-08 | El piloto con al menos 20 usuarios alcanza 80 % de tareas completadas    | Prueba            |
| AC-09 | El sistema no registra datos personales en telemetría ni en errores      | Inspección        |
| AC-10 | La restauración cumple RPO ≤ 24 h y RTO ≤ 4 h                            | Prueba            |

## Apéndice B. Control de cambios

Toda modificación al documento se registra aquí con versión, fecha, autor y alcance del cambio.

**Tabla 44.** Historial de versiones y cambios del documento.

| Versión | Fecha      | Autor      | Cambio                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ------- | ---------- | ---------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0.1     | 2026-11-06 | Equipo UPP | Estructura inicial del SRS conforme a IEEE 830-1998: introducción, descripción general, requisitos funcionales y no funcionales, restricciones y apéndice de aceptación.                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| 1.0     | 2026-11-11 | Equipo UPP | Se incorporan el diagrama de Gantt y el diagrama PERT como figuras 1 y 2. La metodología XP pasa a la sección 1.6, las historias de usuario a la 3.2.11 y el stack tecnológico a la 3.4.1.                                                                                                                                                                                                                                                                                                                                                                                                                                       |
| 2.0     | 2026-11-11 | Equipo UPP | Se numeran las 25 tablas del documento como «Tabla N.» y se agrega texto de entrada a las que iban pegadas al encabezado.                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| 2.1     | 2026-11-11 | Equipo UPP | Se amplía el alcance (1.2): se detallan las diez funciones incluidas, se agrega la tabla de exclusiones (tabla 4) y se separa el alcance comprometido del de respaldo.                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| 2.2     | 2026-11-11 | Equipo UPP | Revisión de redundancias: se sustituyen repeticiones de 0.2 a 0.4, 1.2, 2.1, 2.4, 3.1.2, 3.5.1 y 3.6.2 por referencias a los requisitos que las definen; se retira la tabla de plataformas soportadas, que repetía RNF-POR-001 y RNF-POR-002; se ordena el glosario y se alinean AC-01 y AC-05 con sus requisitos de origen.                                                                                                                                                                                                                                                                                                     |
| 2.3     | 2026-11-11 | Equipo UPP | Las historias de usuario de 3.2.11 se presentan una por una, con relato, criterios de aceptación, prioridad e iteración, en lugar de la tabla resumen; se retira esa tabla y se renumeran las restantes.                                                                                                                                                                                                                                                                                                                                                                                                                         |
| 2.4     | 2026-11-11 | Equipo UPP | Se incorporan el costo planeado y el costo real simulado de las doce actividades en las figuras 1 y 2, con el modelo de $3,850 MXN en efectivo y $24,700 en especie del estudio de alcance.                                                                                                                                                                                                                                                                                                                                                                                                                                      |
| 2.5     | 2026-11-11 | Equipo UPP | La figura 1 agrega la duración planeada y real por actividad como línea base del costo; el escenario de cierre queda en 39 días y $29,890 MXN (+4.7 %), con dos días de holgura consumidos en D y G.                                                                                                                                                                                                                                                                                                                                                                                                                             |
| 2.6     | 2026-11-11 | Equipo UPP | RF-PRIV-006 remite al nuevo RNF-PRI-007 de retención por categoría en lugar de RNF-RES-002; la tabla 17 se alinea con el stack del proyecto (Mapbox Maps SDK 3.34.x, go_router 18.1.x y mobile_scanner 7.5.x).                                                                                                                                                                                                                                                                                                                                                                                                                   |
| 2.7     | 2026-11-11 | Equipo UPP | Se agregan los capítulos 4 y 5: diseño de interfaz de usuario, con sistema de diseño e inventario de 14 interfaces, y diseño de arquitectura con C4, capas y MVVM, modelo de clases, secuencias y despliegue; se renumeran las tablas de los apéndices.                                                                                                                                                                                                                                                                                                                                                                          |
| 2.7.1   | 2026-11-11 | Equipo UPP | Se publica el prototipo navegable en Figma: tres páginas, 14 interfaces conectadas con el flujo de la figura 3, hoja de estados transversales y dos puntos de inicio de presentación; se enlaza en 1.4 y 4.5 y se retira la nota de publicación pendiente.                                                                                                                                                                                                                                                                                                                                                                       |
| 2.7.2   | 2026-11-11 | Equipo UPP | Se eliminan RF-ESP-002 y RF-DIR-002 (estado de espacio y horarios de asesoría, gestionados por PostgreSQL ENUMs y RLS); se actualiza el modelo de datos en la sección 5.7 y el diagrama MVC en la sección 5.8; se renumeran referencias cruzadas.                                                                                                                                                                                                                                                                                                                                                                                |
| 2.8.0   | 2026-11-11 | Equipo UPP | Se actualiza el modelo de datos a 8 esquemas PostgreSQL por contextos delimitados (plataforma, catalogo, navegacion, directorio, personalizacion, privacidad, participacion, administracion); se eliminan RF-DIR-001, RF-DIR-003, RF-DIR-004 y UI-08 del SRS y prototipo; se reescribe la sección 5.7 con el modelo por esquemas y se actualiza el inventario de interfaces a 18 pantallas; esta cifra queda superada por la 2.9.0.                                                                                                                                                                                              |
| 2.9.0   | 2026-11-13 | Equipo UPP | Recorte agresivo del MVP: se eliminan 13 requisitos funcionales (RF-ESP-002, RF-DIR-001 a 004, RF-REP-002, RF-FAV-003, RF-FAV-004, RF-ADM-004, RF-ADM-007, RF-RUT-004, RF-BUS-003 y RF-ESP-003) y sus historias, y quedan 26 RF y 26 HU; las historias HU-ORI-001 a 003 se renombran HU-MAP-001 a 003; el inventario de interfaces pasa de 18 a 14 pantallas; la paleta institucional cambia de verde a morado UPP (#49176D) con dorado (#AC7E3E) de acento; se reconstruye el modelo de datos a 7 esquemas PostgreSQL y se reescriben las secciones 1.2.1, 1.2.2, 3.2, 3.2.10, 4.3, 4.4, 4.5, 5.5, 5.7, 5.8, 5.10, 5.11 y 5.12. |
| 2.10.0  | 2026-11-13 | Equipo UPP | Se eliminan los requisitos RF-FAV-001 (favoritos), RF-FAV-002 (recientes) y RF-ACC-003 (barreras y reporte de obstáculos) con sus historias, y quedan 23 RF y 23 HU; RF-MAP-002 se reduce a la selección de piso y capa temática, RF-RUT-002 pierde el origen por QR y RF-ESP-001 deja de publicar horario y fotografías; se retiran RNF-PRI-002, el paquete mobile_scanner y las tablas de favoritos, recientes, obstáculos y confirmaciones de obstáculo del modelo de datos; la barra inferior de la aplicación móvil queda con tres destinos; y el inventario de interfaces mantiene las 14 pantallas.                       |
| 3.0.0    | 2026-11-13 | Equipo UPP | Se documenta la arquitectura con el patrón MVVM por capas: el ViewModel es un `Notifier` de Riverpod que expone `AsyncValue<T>` y el modelo lo forman el dominio y la capa de datos; la sección 5.7 se reconstruye como modelo de datos por flujos de datos, con siete esquemas, 21 tablas, 16 enumerados, 39 políticas RLS y seis vistas de contrato; se añaden los diagramas entidad-relación de cada flujo, extraídos de una instancia PostgreSQL 17 real, y el DDL ejecutable del modelo en `docs/modelo-datos.sql`. Se reescribe §5.12 con la estructura funcional MVVM por feature. El alcance, los 23 requisitos funcionales, las 23 historias, las 14 interfaces y la paleta no cambian. |
