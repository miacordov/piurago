# PiuraGo - Backend

API REST de PiuraGo: rutas y paraderos de transporte urbano en Piura, reportes GPS colaborativos, ETA y congestion por franja horaria.

- Java 21, Spring Boot, Spring Data JPA, Spring Security + JWT
- PostgreSQL alojado en Neon
- Arquitectura MVC + DAO bajo principios SOLID (controller -> service -> repository -> model)

## Requisitos

- JDK 21 (`java -version` debe mostrar 21)
- No hace falta instalar Maven: el proyecto trae el Maven Wrapper (`./mvnw`)

## Credenciales

**Ninguna credencial vive en este repositorio.** Los valores reales se piden al encargado de la base de datos del equipo por un canal privado (nunca por chat publico, correo ni commits).

| Variable | Que es | Notas |
|---|---|---|
| `SPRING_DATASOURCE_URL` | URL JDBC de Neon | Formato `jdbc:postgresql://<host>/neondb?sslmode=require`. En desarrollo usar el endpoint **directo** (host sin `-pooler`) |
| `SPRING_DATASOURCE_USERNAME` | Usuario de la base | Lo da el panel de Neon |
| `SPRING_DATASOURCE_PASSWORD` | Contrasena de la base | Lo da el panel de Neon |
| `JWT_SECRET` | Clave para firmar los tokens | Minimo 32 caracteres, aleatoria, sin comillas |
| `APP_CORS_ALLOWED_ORIGIN_PATTERNS` | Origenes que pueden llamar a la API desde un navegador | Opcional. Por defecto: localhost. En produccion, el dominio real; nunca `*` |
| `MONITOREO_TOKEN` | Token de las herramientas de monitoreo para `/actuator/metrics` y `/actuator/prometheus` | Opcional. Minimo 24 caracteres, aleatorio (`openssl rand -hex 24`). Sin el, esos endpoints quedan cerrados |
| `SPRING_PROFILES_ACTIVE` | Perfil de Spring | En Render: `prod` (logs en JSON). En local no hace falta |

### Opcion A (recomendada en tu laptop): archivo local

```bash
cp config/application-local.properties.example config/application-local.properties
# editar config/application-local.properties y poner los valores reales
./mvnw spring-boot:run -Dspring-boot.run.profiles=local
```

`config/application-local.properties` esta en el `.gitignore`: Git no lo vera. Vive en `config/` (y no en `src/main/resources/`) para que **no se empaquete dentro del .jar**. Antes de cada commit, confirma con `git status` que no aparece.

### Opcion B: variables de entorno

```bash
export SPRING_DATASOURCE_URL='jdbc:postgresql://<host>/neondb?sslmode=require'
export SPRING_DATASOURCE_USERNAME='<usuario>'
export SPRING_DATASOURCE_PASSWORD='<password>'
export JWT_SECRET='<cadena aleatoria>'
./mvnw spring-boot:run
```

Si falta alguna, la app no arranca y el error indica que no pudo resolver `SPRING_DATASOURCE_URL`, `JWT_SECRET`, etc.

## Rotar credenciales

Hay que rotar siempre que una credencial se haya compartido por un medio inseguro o haya llegado a Git. **Borrar la linea de un archivo no basta**: Git conserva el historial, asi que la credencial anterior se considera comprometida y debe reemplazarse.

1. **Contrasena de Neon.** En el panel de Neon, restablecer la contrasena del rol/usuario de la base. Neon muestra la nueva una sola vez: guardarla en un gestor de contrasenas.
2. **`JWT_SECRET`.** Generar una nueva: `openssl rand -base64 36`. Cambiarla invalida los tokens ya emitidos; los usuarios vuelven a iniciar sesion y las apps anonimas piden un token nuevo.
3. **Actualizar los valores** en cada lugar donde se usan: el `application-local.properties` de cada integrante y, cuando exista el despliegue, las variables de entorno del hosting (Render).
4. **Confirmar** que la app arranca con los valores nuevos y que los anteriores ya no funcionan.

## Probar

```bash
./mvnw test
```

Corre todas las pruebas: las unitarias (Mockito) y las de integracion (`src/test/java/.../integracion/`), que levantan la aplicacion completa con el perfil `test` y una base H2 en memoria. **No necesitan credenciales, ni Neon, ni Docker.** Es lo mismo que ejecuta la CI en cada push y Pull Request.

Prueba rapida con la API corriendo (`http://localhost:8080`):

1. `POST /api/usuarios/anonimo` con `{"deviceUuid": "mi-dispositivo-de-prueba-1", "tipoDispositivo": "POSTMAN"}` devuelve un `token`.
2. `GET /api/rutas` con el header `Authorization: Bearer <token>` devuelve las rutas.

## Base de datos

- `db/schema.sql`: esquema completo. En la base compartida de Neon **ya esta aplicado**; no se ejecuta de nuevo ahi.
- `db/migraciones/`: cambios posteriores al esquema, un archivo por cambio.
  - `001_ruta_datos_servicio.sql`: agrega a `ruta` el tipo de servicio, horario y pasaje.
  - `002_reporte_comunidad.sql`: crea `reporte_comunidad` para el botón "Reportar un cambio" de la app. **Aplicarla antes de desplegar** el backend que la usa: con `ddl-auto=validate`, sin esta tabla el backend no arranca. El perfil `carga` la ejecuta.
  - `003_indice_reporte_gps_fecha.sql`: índice por fecha de `reporte_gps` para la limpieza diaria.
  - `006_viaje_compartido.sql`: crea `viaje_compartido` para "Comparto mi viaje" (token aleatorio, destino, línea, vencimiento y **solo la última posición**, que se borra al terminar o al vencer). **Aplicarla en Neon antes de desplegar.** El perfil `carga` la ejecuta.
  - `005_viaje.sql`: crea `viaje`, el historial de viajes del registrado (línea, paraderos, partida y llegada redondeadas a unos 100 m, inicio, fin y cuántos reportes GPS compartió). **No guarda los puntos GPS del trayecto.** **Aplicarla en Neon antes de desplegar.** El perfil `carga` la ejecuta.
  - `004_lugar_guardado.sql`: crea `lugar_guardado` para "Mis lugares" del usuario registrado. **Aplicarla en Neon antes de desplegar** el backend que la usa (con `ddl-auto=validate`, sin la tabla no arranca). Se puede ejecutar más de una vez. El perfil `carga` la ejecuta.
- `db/seeds/`: datos iniciales.
  - `001_rutas_paraderos_piuratransporta.sql`: las 20 líneas de https://piuratransporta.com/rutas y 170 paraderos **propuestos** con coordenadas de OpenStreetMap (ver `docs/datos/paraderos-propuestos.md`). Se generó a partir de `docs/datos/*.json`.

### Cargar las rutas y paraderos

Con las credenciales de Neon configuradas (archivo local o variables de entorno):

```bash
./mvnw spring-boot:run -Dspring-boot.run.profiles=local,carga   # o solo carga, con variables de entorno
```

El perfil `carga` ejecuta la migración y los seeds antes de que Hibernate valide el esquema, no levanta el servidor web y termina solo. Se puede repetir sin riesgo.

| Seed | Qué hace |
|---|---|
| `db/seeds/001_rutas_paraderos_piuratransporta.sql` | Las 20 líneas de piuratransporta.com con paraderos propuestos. Actualiza las rutas por código, inserta las que falten y solo agrega paraderos a las rutas que no tienen. No borra nada. |
| `db/seeds/002_rutas_plan_regulador.sql` | Datos de la Municipalidad (Plan Regulador, O.M. 092-02-CMPP). Ya no agrega RD-07, RD-12, RD-13 ni RD-17 (ver 003). En las 8 rutas con recorrido oficial guarda ese recorrido y **reemplaza sus paraderos** por los del recorrido oficial (solo si todavía no los tiene). Antes borra el histórico de congestión de los paraderos que se quitan; ese histórico se rehace solo en el siguiente recálculo automático (ver "Cómo se calcula la congestión"). Ver `docs/datos/rutas-plan-regulador.md`. |
| `db/seeds/003_lineas_como_piuratransporta.sql` | Deja activas exactamente las 20 líneas de piuratransporta.com (revisado el 30/11/2026): desactiva RD-07, RD-12, RD-13 (3W Tours) y RD-17, y activa RD-18 y RD-19, que hoy están en servicio. No borra filas: solo cambia `activa`, así se conservan los viajes y reportes que las referencian. |
- `postman/`: coleccion de pruebas de punta a punta (pendiente de agregar).

## Reportes de la comunidad

Los pasajeros avisan desde la app que una ruta cambió o que un paradero es nuevo o ya no existe. Cada reporte queda `PENDIENTE` para que el equipo lo revise.

| Método | Ruta | Quién | Qué hace |
|---|---|---|---|
| POST | `/api/reportes-comunidad` | cualquier usuario con token | Guarda un reporte. Cuerpo: `tipo` (`RUTA_CAMBIO`, `PARADERO_NUEVO`, `PARADERO_NO_EXISTE` u `OTRO`), `descripcion` (obligatoria, hasta 500 caracteres) y, opcionales, `idRuta`, `latitud` y `longitud` (las dos o ninguna, dentro de Perú). Responde `201`. |

### Mis lugares (`/api/lugares-guardados`, solo registrados)

Los lugares que el pasajero guarda (Casa, Estudio, Trabajo, paraderos o nombres propios), para verlos en cualquier dispositivo donde inicie sesión. El anónimo recibe **403**: la app los guarda en su dispositivo y los sube a la cuenta cuando inicia sesión.

| Método | Ruta | Qué hace |
|---|---|---|
| GET | `/api/lugares-guardados` | Lista sus lugares: Casa, Estudio y Trabajo primero, después el resto por fecha. |
| POST | `/api/lugares-guardados` | Guarda uno. Cuerpo: `nombre` (1 a 40 caracteres), `tipo` (`CASA`, `ESTUDIO`, `TRABAJO`, `PARADERO`, `OTRO`), `latitud` y `longitud` (dentro de Perú). Otra `CASA`, `ESTUDIO` o `TRABAJO`, o el mismo nombre sin importar mayúsculas, **reemplaza** al anterior. Hasta 20 lugares: el 21.º responde 400 "Puedes guardar hasta 20 lugares. Borra uno para agregar otro.". Responde `201`. |
| DELETE | `/api/lugares-guardados/{id}` | Borra uno propio (`204`). El de otro usuario responde 404, como si no existiera. |

### Historial de viajes (`/api/viajes`, solo registrados)

Base de "Mi trayecto", las insignias y "Tu mes en PiuraGo". La app registra cada tramo en bus al bajarse.

| Método | Ruta | Qué hace |
|---|---|---|
| POST | `/api/viajes` | Registra un viaje que terminó **ahora**. Cuerpo: `idRuta` y `minutos` (1 a 240) obligatorios; opcionales `idParaderoSubida` e `idParaderoBajada` (deben ser de la línea), `partidaNombre`/`partidaLatitud`/`partidaLongitud` y lo mismo para `llegada` (latitud y longitud juntas, dentro de Perú). El servidor fija `fin` = ahora (Lima) e `inicio` = `fin` − minutos, redondea la partida y la llegada a 3 decimales (unos 100 m), recorta los nombres a 80 caracteres y cuenta los reportes GPS que el usuario compartió en esa línea durante el viaje. Hasta 30 viajes por día. Responde `201` con `idViaje`, `inicio`, `fin` y `compartioGps`. |
| GET | `/api/viajes/aporte` | "Mis insignias": `puntos` (10 por viaje compartido, es decir, con 3 reportes GPS o más), `viajes`, `viajesCompartidos` e `insignias` con `codigo`, `nombre`, `descripcion`, `obtenida`, `progreso` y `meta`: `PRIMER_APORTE` (1 viaje compartido), `GUIA_DE_LINEA` ("Guía de la RD-10": 10 compartidos en su mejor línea), `MADRUGADOR` (5 compartidos que empiezan antes de las 7:00), `CONSTANTE` (compartir en 7 días distintos) y `EXPLORADOR` (5 líneas distintas, compartiendo o no). Sin ranking: cada uno ve solo lo suyo. Se calcula con el historial, sin tabla nueva. |
| GET | `/api/viajes/mi-trayecto` | "Mi trayecto": el trayecto (misma partida y llegada) que más repitió en los últimos 60 días, a esta hora (±90 min) y en el mismo tipo de día (hábil o fin de semana). Hacen falta 3 viajes iguales; si no, `204`. Devuelve partida, llegada, `viajes`, `horaHabitual` (mediana, redondeada a 5 min), `lineas` (las que usó, con su duración habitual y la congestión típica de esa franja y ese día) y la recomendación: `idRutaRecomendada` (la de mayor velocidad en el histórico; sin datos, la que más usa), `salidaSugerida` (la hora habitual menos la demora típica de esa línea) y `consejo`, por ejemplo "A esta hora la RD-10 suele ir lenta. Sal a las 7:10 y toma la I-18: llegas 6 min antes." Si la línea no tiene código, usa su nombre. |
| GET | `/api/viajes/mi-mes` | "Tu mes en PiuraGo": `?mes=2026-11` (sin parámetro, el mes actual de Lima). Devuelve `viajes`, `minutosABordo`, `dias` con viaje, `lineas` distintas, `lineaFavorita`, `destinoFavorito`, `viajesCompartidos`, `puntos` del mes y `viajesMesAnterior`. `400` con "El mes va como 2026-11" o "Ese mes todavía no llega". |
| DELETE | `/api/viajes` | "Borrar mi historial": borra todos sus viajes. Responde `{"borrados": N}`. |

### Comparto mi viaje (`/api/viajes-compartidos`, solo registrados; página pública)

El registrado crea un enlace temporal para que un contacto vea por dónde va. El contacto no necesita la app ni cuenta: el enlace abre una página que sirve el mismo backend.

| Método | Ruta | Quién | Qué hace |
|---|---|---|---|
| POST | `/api/viajes-compartidos` | registrado | Cuerpo `destinoNombre` (obligatorio, se recorta a 80) e `idRuta` (opcional). Crea un token de 43 caracteres (32 bytes de `SecureRandom`), vence a las **3 horas** y termina el enlace que tuviera abierto. Responde `201` con `token`, `ruta` (`/v/<token>`) y `venceEn`. |
| PUT | `/api/viajes-compartidos/{token}/posicion` | la dueña | `latitud`, `longitud` (dentro de Perú), `etapa` (`CAMINANDO`, `ESPERANDO` o `A_BORDO`) y `paraderosRestantes`. Reemplaza la anterior: **no se guarda el recorrido**. `404` si no es suyo, terminó o venció. |
| DELETE | `/api/viajes-compartidos/{token}` | la dueña | Lo termina y borra la posición. |
| GET | `/api/publico/viajes-compartidos/{token}` | cualquiera | `estado` (`EN_CAMINO`, `TERMINADO`, `VENCIDO`), `destinoNombre`, `linea`, y solo en camino `latitud`, `longitud`, `actualizadoEn`, `etapa` y `paraderosRestantes`. **Sin nombre ni correo.** `Cache-Control: no-store`; límite de 60 consultas por minuto por IP (`piurago.seguridad.limite-ip-viaje-compartido-por-minuto`), luego `429` con `Retry-After`. |
| GET | `/v/{token}` | cualquiera | Página HTML (`src/main/resources/publico/viaje-compartido.html`) que consulta los datos cada 15 s y muestra "Va a UTP en la RD-10", la etapa, los paraderos que faltan y "Ver en el mapa" (OpenStreetMap). Con `X-Robots-Tag: noindex`, `Referrer-Policy: no-referrer` y una política de contenido que no permite scripts de afuera. |

Un token con caracteres que no son de Base64 para URL ni se consulta (`404`). La tarea `CierreViajesCompartidosProgramado` cierra cada 10 minutos (`piurago.viaje-compartido.cierre-ms`) los enlaces vencidos que nadie terminó y borra su posición.

## Cómo se calcula el ETA

`GET /api/reportes-gps/eta/{idRuta}` responde cuánto falta para la próxima unidad y su `origen`. Lo calcula `EtaServiceImpl`, igual para todas las rutas:

- **`REAL`:** hay un pasajero de esa línea compartiendo su viaje, con **dos reportes suyos en los últimos 5 minutos**.
  - **Pasajero:** la velocidad se calcula solo con los reportes de ese pasajero; no se mezclan buses distintos de la misma línea.
  - **Destino:** el ETA es al **siguiente paradero**, el más cercano de los paraderos a los que el bus se está acercando. Vale en la ida y en la vuelta.
  - **Velocidad:** la del momento. Si el bus está detenido (menos de 3 km/h) o la medida es ruido del GPS (más de 100 km/h), se usa la velocidad típica de la línea en la franja y el día actuales (`historico_congestion`). Si la línea no tiene histórico, se usan 15 km/h.
- **`SIMULADO`:** nadie comparte su viaje en esa línea ahora. Sale de la frecuencia de la línea y la hora; la app lo indica como "Tiempo estimado".

El resultado se guarda 10 segundos (`CacheConfig`): en cuanto alguien empieza a compartir su viaje, el ETA de esa línea pasa a `REAL`.

**Límites:**
- La distancia al paradero es en línea recta, no por las calles.
- Las horas usan la zona de Piura (`America/Lima`) aunque el servidor esté en otra, como UTC en Render: `PiuragopiuraBackendApplication` la fija al arrancar. No hay que configurar nada en Render.

## Cómo se calcula la congestión

La congestión sale de los mismos reportes GPS de los pasajeros, igual para todas las rutas. Se guarda en `historico_congestion` por franja (`MANANA_PICO` 6-9 h, `MEDIO_DIA` 10-16 h, `TARDE_PICO` 17-20 h, `NOCHE`) y día (`LUN`…`DOM`).

- **Recálculo automático:** cada hora, `RecalculoCongestionProgramado` recalcula todas las rutas activas con los reportes de los últimos 28 días. La primera vez corre 2 minutos después de arrancar. Las rutas sin reportes se saltan.
  - Cada desplazamiento entre dos reportes seguidos de un mismo pasajero da una velocidad. Se descartan los de más de 10 minutos y los de más de 100 km/h.
  - Se guarda un registro por **ruta completa** (`id_paradero` vacío) y uno por cada **tramo entre dos paraderos seguidos** (`id_paradero` = el paradero donde empieza el tramo). Un desplazamiento cuenta para el tramo más cercano, si pasa a menos de 300 m.
  - **Nivel:** `ALTA` por debajo de 10 km/h, `MEDIA` por debajo de 18 km/h y `BAJA` desde ahí. La demora es en minutos por km frente a ir a 25 km/h.
- **Endpoints:**

| Método | Ruta | Quién | Qué hace |
|---|---|---|---|
| GET | `/api/historico-congestion/resumen?franjaHoraria=&diaSemana=` | cualquier usuario con token | Congestión de la ciudad: nivel general, velocidad y demora promedio, nivel de cada franja del día y los 5 tramos más lentos (ruta, paraderos, minutos de más). Sin parámetros usa la franja y el día de ahora. Sin datos, el nivel viene vacío. |
| GET | `/api/historico-congestion/ruta/{idRuta}` | cualquier usuario con token | Todos los registros de una ruta. |
| GET | `/api/historico-congestion/exportar` | cualquier usuario con token | Descarga el histórico en Excel (`congestion-piura-AAAA-MM-DD.xlsx`), con una hoja por ruta y otra por tramo, ordenadas por línea, día y franja. |
| POST | `/api/historico-congestion/recalcular-todas` | solo registrados | Fuerza el recálculo de todas las rutas sin esperar la hora. |
| POST | `/api/historico-congestion/recalcular?idRuta=&franjaHoraria=&diaSemana=` | solo registrados | Recalcula una ruta en una franja y un día. |

El Excel se arma con **Apache POI** (`ExportacionCongestionServiceImpl`). El ancho de las columnas se calcula con el largo del texto y no con `autoSizeColumn`, porque este necesita fuentes del sistema y las imágenes de Docker livianas, como la de Render, pueden no traerlas.

Se configura con `piurago.congestion.recalculo-ms` (cada cuánto, por defecto 1 hora), `piurago.congestion.recalculo-inicial-ms` y `piurago.congestion.recalculo-automatico=false` para apagarlo.

## Monitoreo

Logs con niveles y `requestId` (JSON en el perfil `prod`), metricas propias con Micrometer, `/actuator/health` publico para UptimeRobot y `/actuator/metrics` y `/actuator/prometheus` con el token de monitoreo. Plan completo (indicadores, umbrales, frecuencia y responsables): [docs/monitoreo/plan-monitoreo.md](../docs/monitoreo/plan-monitoreo.md).

```bash
curl -H "Authorization: Bearer $MONITOREO_TOKEN" https://piurago.onrender.com/actuator/metrics/piurago.colaboradores.activos
```

## Estructura

```
src/main/java/com/piuragopiura/piuragopiura_backend/
  controller/   recibe la peticion y responde con DTOs
  service/      reglas de negocio (interfaces) y service/impl (implementaciones)
  repository/   acceso a la base de datos (DAO)
  model/        entidades JPA = tablas
  dto/          objetos que viajan por la red
  security/     JWT, filtro de autenticacion, CORS
  config/       cache (Guava)
  exception/    manejo global de errores
```
