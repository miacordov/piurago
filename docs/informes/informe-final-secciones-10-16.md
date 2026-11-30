# PiuraGo: borrador de las secciones 10 a 16 del informe final

> Borrador para pasar al documento Word del cuarto avance y entrega final. Sigue la estructura oficial (secciones 10 a 16). Los números de pruebas son los medidos en cada rama el 29 de noviembre de 2026; **hay que volver a contarlos cuando todas las ramas estén fusionadas en `main`** (ver "Antes de entregar", al final). Las figuras indican qué captura tomar.

---

## 10. Pruebas de software y seguridad

### 10.1. Plan de pruebas del proyecto

**Objetivo general.** Verificar que PiuraGo cumple los requerimientos funcionales (RF-01 a RF-09) y no funcionales (RNF-01 a RNF-08). Se pone especial atención en las reglas de privacidad del GPS colaborativo y en la seguridad de la API.

**Objetivos específicos.**
1. Comprobar la lógica de negocio del backend (ETA, congestión, retención, protección contra abuso) con pruebas unitarias aisladas de la base de datos.
2. Comprobar el funcionamiento conjunto de controller, service, repository y base de datos, con Spring Security y JWT reales, mediante pruebas de integración.
3. Comprobar los flujos de la aplicación Flutter (login, rutas, mapa, viaje a bordo, compartir ubicación, congestión) con pruebas de widgets.
4. Identificar vulnerabilidades con pruebas de seguridad automatizadas, escaneo dinámico (OWASP ZAP) y análisis de dependencias (OSV-Scanner).

**Alcance.**

| Dentro del alcance | Fuera del alcance |
|---|---|
| API REST (autenticación, rutas, paraderos, reportes GPS, ETA, posiciones, congestión, exportación, reportes de la comunidad) | Pruebas de carga a escala real (el piloto usa planes gratuitos) |
| Reglas de privacidad: opt-in, permiso del sistema, anonimato y retención | Verificación de que el colaborador esté a bordo (N-03) |
| Aplicación Flutter web y Android (lógica y widgets) | Pruebas en iOS |
| Scripts de mantenimiento (backup y restauración) | Pruebas de usabilidad con usuarios finales a gran escala |

**Tipos de prueba y herramientas.**

| Tipo | Qué verifica | Herramienta |
|---|---|---|
| Unitarias (backend) | Servicios con dependencias simuladas | JUnit 5, Mockito, AssertJ |
| Integración (backend) | Flujo HTTP completo hasta la base de datos | Spring Boot Test, MockMvc, H2 (modo PostgreSQL) |
| Unitarias y de widgets (frontend) | Modelos, repositorios HTTP, planificador, pantallas | `flutter_test`, `fake_async`, `http/testing` |
| Seguridad | Autenticación, autorización, validación, límites contra abuso, cabeceras, datos sensibles en logs | MockMvc, OWASP ZAP, OSV-Scanner |
| Mantenimiento | Backup y restauración idénticos | Bash, PostgreSQL en Docker, ShellCheck |
| Integración continua | Que todo pase en cada push y Pull Request | GitHub Actions |

**Estrategia: TDD.** En cada funcionalidad se hizo primero el commit `test(...)` con la prueba en rojo y luego el commit `feat(...)` o `fix(...)` que la pone en verde, como exige el curso. El historial de Git lo evidencia (Figura sugerida: `git log --oneline` mostrando pares test/feat).

**Criterios de aceptación.** El 100 % de las pruebas automatizadas en verde en la CI. Cero fallos (FAIL) en OWASP ZAP. Cero vulnerabilidades conocidas en dependencias, o vulnerabilidades justificadas.

### 10.2. Implementación de pruebas de software

**Backend (`backend/src/test/java/...`).**

| Clase de prueba | Tipo | Qué verifica |
|---|---|---|
| `EtaServiceImplTest`, `EtaHaciaParaderoServiceImplTest` | Unitaria | ETA REAL con colaboradores, SIMULADO sin ellos, velocidad histórica, ETA hacia un paradero |
| `HistoricoCongestionServiceImplTest`, `FranjaHorariaTest` | Unitaria | Congestión por tramos, franjas horarias, resumen de la ciudad |
| `ReporteGpsServiceImplTest`, `PosicionesServiceImplTest` | Unitaria | Registro de reportes, coordenadas dentro del Perú, posiciones anónimas, conteo de colaboradores |
| `RetencionGpsServiceImplTest`, `RetencionGpsProgramadaTest` | Unitaria | Borrado de reportes de más de 30 días (RNF-08) |
| `UsuarioServiceImplTest`, `JwtUtilTest`, `JwtAuthFilterTest` | Unitaria | BCrypt, correos duplicados, emisión y validación de JWT |
| `ProteccionAbusoServiceImplTest` | Unitaria | Bloqueo tras logins fallidos, límite de altas y de reportes GPS |
| `ExportacionCongestionServiceImplTest` | Unitaria | Archivo Excel con Apache POI |
| `FlujoPasajeroIntegracionTest` | Integración | Registro → login → anónimo → paraderos → ETA SIMULADO/REAL → posiciones sin identidad |
| `SeguridadApiIntegracionTest` | Integración / seguridad | 401 sin token o con token alterado, 403 por rol, validación de entradas |
| `ProteccionAbusoIntegracionTest` | Integración / seguridad | Respuestas 429 con `Retry-After` y cabeceras de seguridad |
| `MonitoreoIntegracionTest` | Integración | `requestId`, métricas protegidas, logs sin datos personales |
| `ActuatorConfiguracionTest`, `LogbackConfiguracionTest`, `PropiedadesSinSecretosTest`, `SwaggerDocsTest` | Configuración | Actuator, logs, ausencia de secretos, OpenAPI |

Las pruebas de integración usan el perfil `test`: una base H2 en memoria en modo PostgreSQL. Así corren en cualquier computadora y en la CI **sin credenciales de Neon ni Docker**.

**Frontend (`frontend/test/...`).** Prueban los modelos (`Eta`, `Ruta`, `Paradero`, `PosicionesRuta`), los repositorios HTTP con un cliente simulado (`MockClient`), el planificador de viaje (compartir ubicación opt-in, detenerse al bajar, transbordos, no enviar GPS con datos de respaldo), el reportador GPS con *throttle* y las pantallas (login, rutas, mapa, guía a bordo, congestión, exportar a Excel). `FakeServicioUbicacion` reemplaza al GPS real y permite probar el permiso concedido, el denegado y el GPS apagado.

**Scripts.** `scripts/probar_backup_restore.sh` respalda una base PostgreSQL de prueba, la restaura en otra y compara filas y contenido. También comprueba que se rechace un respaldo dañado.

### 10.3. Evidencias de ejecución de las pruebas

| Suite | Comando | Resultado medido |
|---|---|---|
| Backend completo | `cd backend && ./mvnw test` | 153 pruebas, 0 fallos, 0 errores (rama `fix/backend-seguridad`) |
| Frontend | `cd frontend && flutter analyze && flutter test` | `analyze` sin problemas; 361 pruebas en verde (rama de combis), 0 fallos |
| Backup y restauración | `./scripts/probar_backup_restore.sh` | Base restaurada idéntica a la original |
| CI | GitHub Actions, workflow `CI PiuraGo` | Jobs de backend, frontend y scripts en verde |

**Capturas a incluir:** (a) terminal con `./mvnw test` y la línea `Tests run: ..., Failures: 0, Errors: 0`; (b) terminal con `flutter test` → `All tests passed!`; (c) pestaña *Actions* de GitHub con la CI en verde; (d) un PR con *All checks have passed*; (e) `git log --oneline` mostrando pares `test(...)` → `feat(...)`.

### 10.4. Identificación de vulnerabilidades y riesgos de seguridad

Se protegen cinco activos: la ubicación de los colaboradores, las credenciales (contraseñas, JWT, `deviceUuid`), los datos personales, la integridad del ETA y la congestión, y los secretos de infraestructura. Se identificaron **16 riesgos**, clasificados con OWASP API Security Top 10 (2023). Entre ellos:

- envío de coordenadas inventadas como GPS (integridad);
- fuerza bruta en el login;
- inundación de reportes GPS;
- alta masiva de usuarios falsos;
- `deviceUuid` predecible;
- falta de cabeceras de seguridad;
- datos personales en los logs;
- métricas expuestas;
- respaldos descargables en un repositorio público;
- credencial compartida por un medio inseguro;
- despliegue desactualizado.

La tabla completa, con severidad y estado, está en `docs/seguridad/reporte-pruebas-seguridad.md` (Anexo 16.2).

### 10.5. Herramientas y técnicas de pruebas de seguridad

| Técnica | Herramienta | Resultado |
|---|---|---|
| Pruebas automatizadas de seguridad | JUnit 5 + MockMvc | 401, 403, 422/400, 429 y cabeceras verificados en cada build |
| Escaneo dinámico (DAST) | OWASP ZAP (`zap-api-scan.py`, guiado por OpenAPI y autenticado) | 1.er escaneo: 119 PASS, 0 FAIL, 1 WARN. Tras corregir: **120 PASS, 0 FAIL, 0 WARN** |
| Análisis de dependencias (SCA) | OSV-Scanner sobre un SBOM CycloneDX | 235 paquetes (135 Maven + 100 Flutter), **0 vulnerabilidades conocidas** |
| Vigilancia continua | Dependabot | PRs semanales de actualización |
| Análisis estático de scripts y pipelines | ShellCheck, actionlint | Sin observaciones |
| Revisión de código y modelado de amenazas | Manual, OWASP API Top 10 | Riesgos de lógica de negocio que los escáneres no detectan |

**Observaciones levantadas** (Taller de Pruebas de Seguridad):

1. El viaje en vivo ya no envía coordenadas de paraderos.
2. Límite de intentos de login.
3. Límite de reportes GPS por usuario.
4. Límite de altas de usuarios.
5. `deviceUuid` con 128 bits aleatorios.
6. Cabeceras CSP, X-Frame-Options, Referrer-Policy, Permissions-Policy y Cross-Origin-Resource-Policy. La última es la que advirtió ZAP; se levantó con TDD y se verificó con un segundo escaneo.
7. Logs sin coordenadas, correos ni contraseñas.
8. Métricas solo con token.
9. Respaldos cifrados con AES-256.

**Figuras sugeridas:** el resumen de `docs/seguridad/zap/zap-1-antes.html` y `zap-2-despues.html`, y la salida de OSV-Scanner.

---

## 11. Despliegue de la aplicación

### 11.1. Preparación del entorno de despliegue

| Componente | Servicio (plan gratuito) | Detalle |
|---|---|---|
| Backend Java | **Render** (Web Service con Docker) | Imagen construida con el `Dockerfile` del repositorio; Java 21 |
| Base de datos | **Neon** (PostgreSQL serverless) | Conexión con `sslmode=require`; esquema en `backend/db/schema.sql` y migraciones en `backend/db/migraciones/` |
| Frontend web | **Netlify** | `https://piuragoo.netlify.app` (build de Flutter web) |
| App Android | APK de Flutter | Distribución directa durante el piloto |
| Monitoreo externo | UptimeRobot | Consulta `/actuator/health` cada 5 minutos |

Requisitos locales para compilar: JDK 21 (Maven se usa mediante el Maven Wrapper, sin instalarlo), Flutter estable, Git y, opcionalmente, Docker.

### 11.2. Configuración del proyecto con Maven y gestión de dependencias

El backend usa **Spring Boot 4.2.0** como proyecto padre (`spring-boot-starter-parent`), que fija versiones compatibles de todas las dependencias de Spring. El proyecto se construye con el **Maven Wrapper** (`./mvnw`), así que todos usan la misma versión de Maven.

| Dependencia | Uso en PiuraGo |
|---|---|
| `spring-boot-starter-webmvc`, `-validation`, `-data-jpa`, `-security`, `-actuator` | API REST, validación, JPA/Hibernate, seguridad y monitoreo |
| `postgresql` | Driver de Neon |
| `jjwt-api/impl/jackson` 0.13.0 | Firma y validación de JWT |
| `guava` 33.8.0 | Caché del ETA y contadores contra abuso |
| `poi-ooxml` 6.0.0 | Exportación de la congestión a Excel |
| `commons-lang3` 3.22.0 | Utilidades de texto |
| `springdoc-openapi-starter-webmvc-ui` 3.2.1 | Swagger UI y OpenAPI (RNF-04) |
| `micrometer-registry-prometheus` | Métricas en formato Prometheus |
| `h2` (solo `test`) | Base en memoria para las pruebas de integración |

**Perfiles:** `local` (credenciales en `config/application-local.properties`, ignorado por Git), `test` (H2), `prod` (logs en JSON) y `carga` (ejecuta las migraciones y los seeds, y termina). **Dependabot** propone actualizaciones semanales y la CI las valida antes de fusionarlas.

### 11.3. Configuración del servidor y de los servicios

**Render (backend).** Web Service con *Runtime: Docker*. Variables de entorno:

| Variable | Valor |
|---|---|
| `SPRING_DATASOURCE_URL` | `jdbc:postgresql://<host-neon>/neondb?sslmode=require` |
| `SPRING_DATASOURCE_USERNAME` / `SPRING_DATASOURCE_PASSWORD` | Credenciales de Neon |
| `JWT_SECRET` | 32+ caracteres aleatorios |
| `APP_CORS_ALLOWED_ORIGIN_PATTERNS` | `https://piuragoo.netlify.app` |
| `SPRING_PROFILES_ACTIVE` | `prod` |
| `MONITOREO_TOKEN` | 24+ caracteres aleatorios |

`server.forward-headers-strategy=native` permite conocer la IP real del cliente detrás del proxy de Render. El *health check* de Render apunta a `/actuator/health`.

**Neon.** Base `neondb`. Antes del primer despliegue hay que aplicar las migraciones pendientes, porque con `ddl-auto=validate` el backend no arranca si falta una tabla. Respaldos: el workflow diario de GitHub Actions y el historial propio de Neon.

**Netlify (frontend).** Se publica la carpeta `frontend/build/web`, compilada con la URL del backend:
```bash
flutter build web --release --dart-define=API_URL=https://piurago.onrender.com
```

**Swagger/OpenAPI.** `https://piurago.onrender.com/swagger-ui/index.html` (documentación automática, RNF-04).

### 11.4. Compilación, empaquetado y generación del desplegable

1. **Pruebas:** `./mvnw test` (también las ejecuta la CI).
2. **Empaquetado:** `./mvnw package -DskipTests` genera `target/piuragopiura-backend-0.0.1-SNAPSHOT.jar` (*fat jar* ejecutable con Tomcat embebido).
3. **Imagen Docker** (la que usa Render): el `Dockerfile` tiene dos etapas. La etapa `build` (`eclipse-temurin:21-jdk`) descarga las dependencias y ejecuta `./mvnw package`. La etapa final (`eclipse-temurin:21-jre`) copia solo el `.jar`, de modo que la imagen es más liviana y no lleva el código fuente. Arranca con `java -XX:MaxRAMPercentage=75 -jar app.jar`.
4. **Despliegue:** cada merge a `main` dispara un nuevo deploy en Render, que se puede volver al anterior con *Rollback*.
5. **Frontend:** `flutter build web --release` (Netlify) y `flutter build apk --release` (Android).

### 11.5. Evidencias del despliegue

Capturas a incluir:
- panel de Render con *Deploy succeeded / Live* y el commit desplegado;
- logs de arranque en JSON;
- `https://piurago.onrender.com/actuator/health` respondiendo `{"status":"UP"}`;
- Swagger UI;
- la app en `https://piuragoo.netlify.app` consultando rutas reales;
- el APK instalado en un Android;
- la salida de `./scripts/verificar_salud.sh https://piurago.onrender.com` con "todo en orden".

> **Pendiente antes de tomar estas capturas:** el 29/11/2026, `verificar_salud.sh` detectó que la versión desplegada en Render es antigua (`/actuator/health` respondía 401). Hay que redesplegar `main` cuando se fusionen las ramas.

---

## 12. Monitoreo de la aplicación

Implementado y documentado en `docs/monitoreo/plan-monitoreo.md`. Resumen para el informe:

- **12.1. Aspectos monitoreados:** disponibilidad, tiempo de respuesta (p50, p95, p99), errores 5xx, actividad colaborativa (reportes GPS y colaboradores activos), proporción de ETA REAL frente a SIMULADO, logins fallidos, base de datos, tareas programadas y memoria del contenedor.
- **12.2. Logs:** Logback con niveles (ERROR, WARN, INFO, DEBUG). En producción, JSON estructurado (formato ECS) con un `requestId` por petición, que también va en la cabecera `X-Request-Id`. Los logs no guardan coordenadas, contraseñas ni correos completos.
- **12.3. Plan:** 10 indicadores, cada uno con su fuente, umbral de alerta, frecuencia de revisión y responsable. Herramientas: Spring Boot Actuator + Micrometer (`/actuator/health` público; `/actuator/metrics` y `/actuator/prometheus` con token), UptimeRobot y el panel de Render.
- **12.4. Evidencias:** monitor de UptimeRobot, `curl` a las métricas (401 sin token y valores con token), logs JSON en Render y las pruebas `MonitoreoIntegracionTest` en verde.

---

## 13. Mantenimiento de la aplicación

Implementado y documentado en `docs/mantenimiento/plan-mantenimiento.md`. Resumen:

- **13.1. Preventivo:** backup diario cifrado de Neon (GitHub Actions, 03:00), prueba mensual de restauración, retención automática de reportes GPS (03:30, `@Scheduled`), recálculo horario de la congestión, revisión de salud cada 6 horas, Dependabot, rotación de credenciales y actualización de rutas. **Correctivo:** errores 5xx (rastreados con el `requestId`), caídas, restauración de datos, dependencias vulnerables y credenciales expuestas.
- **13.4. Procedimiento de actualización y corrección:** issue → rama → prueba en rojo → corrección en verde → PR con CI y revisión → merge → deploy automático → verificación → rollback si hace falta.
- **13.5. Plan:** tabla de actividades con tipo, frecuencia, herramienta y responsable.
- **Scripts:** `backup_db.sh`, `restaurar_db.sh`, `verificar_salud.sh` y `probar_backup_restore.sh`. Probados con PostgreSQL en Docker; ShellCheck sin observaciones.

---

## 14. Conclusiones y recomendaciones

### Conclusiones

1. Se construyó una aplicación multiplataforma (Flutter web y Android, backend Spring Boot y PostgreSQL en Neon) que permite consultar rutas y paraderos, planificar viajes con transbordos, ver el ETA y la congestión histórica y compartir la ubicación de forma voluntaria. Cumple el objetivo general de apoyar la planificación de los desplazamientos en Piura sin depender de GPS instalados en las combis.
2. El GPS colaborativo respeta la privacidad desde el diseño:
   - el consentimiento es distinto del permiso del sistema;
   - la ubicación está apagada por defecto;
   - las posiciones se exponen de forma anónima;
   - los reportes se borran a los 30 días;
   - los logs no guardan datos personales.

   Cuando no hay colaboradores, la app lo dice y muestra un tiempo estimado, sin simular ubicaciones.
3. La arquitectura MVC + DAO con principios SOLID y el desarrollo guiado por pruebas permitieron agregar funcionalidades (ETA por paradero, protección contra abuso, monitoreo) sin romper lo existente. Lo respaldan más de 150 pruebas del backend y más de 350 del frontend, ejecutadas en cada Pull Request.
4. Las pruebas de seguridad (pruebas automatizadas, OWASP ZAP y OSV-Scanner) encontraron y permitieron corregir riesgos reales: datos GPS inventados, fuerza bruta, un identificador predecible y cabeceras faltantes. El escaneo final no tuvo fallos ni advertencias.
5. El proyecto queda preparado para operar con costo cero: despliegue en Render, Neon y Netlify, monitoreo con Actuator y UptimeRobot, y mantenimiento automatizado con backups cifrados y tareas programadas.

### Recomendaciones

1. Antes de la entrega: rotar la contraseña de Neon y el `JWT_SECRET`, redesplegar `main` en Render y configurar UptimeRobot y los secretos del backup.
2. Cargar los recorridos y paraderos oficiales de todas las líneas cuando la Municipalidad los publique, y mantenerlos con el procedimiento de la sección 13.
3. Hacer un piloto con una comunidad universitaria concentrada, para reunir suficientes colaboradores y medir la precisión real del ETA.
4. Agregar un rol de administrador para las operaciones costosas y un tablero (Grafana Cloud) sobre `/actuator/prometheus`.
5. Evaluar el GPS en segundo plano (servicio en primer plano de Android) cuidando la batería y el consentimiento.
6. Coordinar las tareas del equipo en el tablero de GitHub para evitar trabajo duplicado en paralelo.

---

## 15. Referencias bibliográficas (APA 7)

- Apache Software Foundation. (2026). *Apache POI: The Java API for Microsoft documents*. https://poi.apache.org/
- Beck, K. (2003). *Test-driven development: By example*. Addison-Wesley Professional.
- Elastic. (2025). *Elastic Common Schema (ECS) reference*. https://www.elastic.co/guide/en/ecs/current/index.html
- Flutter. (2026). *Testing Flutter apps*. https://docs.flutter.dev/testing/overview
- GitHub. (2026). *GitHub Actions documentation*. https://docs.github.com/actions
- Google. (2026). *OSV-Scanner documentation*. https://google.github.io/osv-scanner/
- Martin, R. C. (2018). *Clean architecture: A craftsman's guide to software structure and design*. Prentice Hall.
- Micrometer. (2026). *Micrometer documentation*. https://docs.micrometer.io/micrometer/reference/
- Neon. (2026). *Neon documentation: Branching and backups*. https://neon.com/docs
- OWASP Foundation. (2023). *OWASP API Security Top 10 2023*. https://owasp.org/API-Security/
- OWASP Foundation. (2026). *ZAP: API scan*. https://www.zaproxy.org/docs/docker/api-scan/
- OWASP Foundation. (2026). *CycloneDX specification*. https://cyclonedx.org/
- PostgreSQL Global Development Group. (2026). *pg_dump y pg_restore*. https://www.postgresql.org/docs/current/app-pgdump.html
- QOS.ch. (2026). *The logback manual*. https://logback.qos.ch/manual/index.html
- Render. (2026). *Deploy a Docker image / Web services*. https://render.com/docs
- VMware. (2026). *Spring Boot reference documentation: Actuator, logging and testing*. https://docs.spring.io/spring-boot/reference/index.html

---

## 16. Anexos

### 16.1. Capturas del funcionamiento del sistema
Pantallas a capturar (textos reales de la app):
- "BIENVENIDO A PIURAGO" (login) y "Continuar como pasajero anónimo".
- "Activar ubicación".
- Rutas: "TRANSPORTE URBANO", el buscador y la lista de líneas.
- "RUTA SELECCIONADA" con el ETA, el aviso "Sin colaboradores ahora: tiempo estimado" o "En vivo: N pasajeros comparten el GPS", y las combis en el mapa.
- "PLANIFICAR VIAJE" con transbordos.
- "Estoy a bordo" → "Vas a bordo", con "Ayudar a otros: compartir mi ubicación (anónima)" y "Compartiendo tu ubicación".
- "Ya bajé" → "Llegaste" y "Gracias por compartir tu ubicación".
- "Congestión en Piura" con "Exportar a Excel".
- "Reportar un cambio".

### 16.2. Evidencias de las pruebas de software y seguridad
`docs/seguridad/reporte-pruebas-seguridad.md`, `docs/seguridad/zap/` (reportes antes y después), `docs/seguridad/dependencias/` (OSV-Scanner y SBOM) y las capturas de la sección 10.3.

### 16.3. Evidencias del despliegue
Las capturas de la sección 11.5.

### 16.4. Evidencias del monitoreo y del mantenimiento
UptimeRobot, métricas, logs JSON, ejecuciones de los workflows "Backup diario de la base" y "Salud del backend", y la salida de `probar_backup_restore.sh`.

### 16.5. Repositorio
https://github.com/miacordov/piurago

### 16.6. Manuales
`docs/manuales/manual-usuario.md` y `docs/manuales/manual-tecnico.md`.

---

## Correcciones al documento del avance 3 (coherencia código–documentación)

El criterio "Coherente" de la rúbrica pide que el documento y el código coincidan. En el documento del avance 3 hay que corregir:

| Dice el avance 3 | Dice el código | Corrección |
|---|---|---|
| Spring Boot 4.1.1 | `pom.xml`: 4.2.0 (actualizado por Dependabot) | Poner 4.2.0 |
| Ejemplo `GET /rutas/{id}/eta?paraderoId=` en `RutaController` | ETA de la ruta: `GET /api/reportes-gps/eta/{idRuta}`; ETA hacia un paradero: `GET /api/rutas/{id}/eta?paradero={idParadero}` | Actualizar el fragmento y los endpoints (todos llevan el prefijo `/api`) |
| Exportación en `GET /historico-congestion/exportar/excel` | `GET /api/historico-congestion/exportar` | Corregir la ruta |
| `GlobalExceptionHandler` y `JwtAuthFilter` registran logs | Ahora `GlobalExceptionHandler`, `RegistroPeticionesFilter`, `AuthController` y las tareas programadas registran logs; `JwtAuthFilter` no | Describir el registro actual (sección 12.2) |
| `ReporteGpsServiceImpl` invalida la caché del ETA tras cada reporte | La caché del ETA expira sola a los 10 s | Corregir la descripción de la Tabla 7 |
| Polling del mapa cada 15–20 s | El mapa consulta los buses en vivo cada 8 s, y el GPS se envía cada 7 s | Ajustar RF-06/RNF-01 o justificar el cambio |
| Suite validada con `./mvnw test -Dtest='JwtUtilTest,*ServiceImplTest'` | La CI ejecuta `./mvnw test` completo (unitarias + integración) | Actualizar; también en `CONTRIBUTING.md` |
| Tabla 7 con 8 clases de prueba | Hay más de 25 clases (integración, seguridad, monitoreo, configuración) | Usar la tabla de la sección 10.2 |
| Geofencing (RF-09) | No implementado | Declararlo fuera del alcance (Could) en el informe final |

## Antes de entregar

1. Fusionar en orden la cadena del frontend (#79 → … → #84 y el PR de corrección del modo de respaldo) y la del backend (P6 → P3 → P4 → P5).
2. En `main`, volver a correr `./mvnw test` y `flutter test`, y **reemplazar los números de la sección 10.3**.
3. Redesplegar Render, configurar UptimeRobot y los secretos, y tomar las capturas de las secciones 11.5, 12.4 y 16.
4. Rotar la contraseña de Neon y el `JWT_SECRET`.
