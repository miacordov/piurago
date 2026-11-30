# Manual técnico de PiuraGo

Guía para instalar, ejecutar, probar, desplegar y mantener PiuraGo. Complementa a `backend/README.md`, `frontend/README.md`, `docs/guia-backend.md`, `docs/monitoreo/plan-monitoreo.md`, `docs/mantenimiento/plan-mantenimiento.md` y `docs/seguridad/reporte-pruebas-seguridad.md`.

## 1. Arquitectura

```
Flutter (web / Android)  --HTTP + JWT-->  API REST Spring Boot (Render)  --JPA-->  PostgreSQL (Neon)
  core / data / features                  controller → service → repository → model
```

- **Backend** (`backend/`): Java 21 y Spring Boot 4.2.0, con MVC + DAO y principios SOLID.
  - Los `controller` solo atienden HTTP y dependen de las interfaces de `service`.
  - Las implementaciones están en `service/impl`.
  - Los `repository` (Spring Data JPA) solo usan `model`.
  - Los DTO están separados de las entidades.
  - Otros paquetes: `security` (JWT, filtros, configuración), `monitoreo` (logs por petición, métricas), `exception` (manejo centralizado), `tarea` (`@Scheduled`), `config`.
- **Frontend** (`frontend/lib/`):
  - `core`: tema, rutas, utilidades.
  - `data`: modelos, repositorios HTTP y de prueba intercambiables, ubicación.
  - `features`: pantallas por funcionalidad (auth, routes, map, viaje, congestion, reportes).
- **Base de datos:** `usuario` (con las subclases `usuario_registrado` y `usuario_anonimo`), `ruta`, `paradero`, `reporte_gps`, `historico_congestion`, `reporte_comunidad`. El esquema está en `backend/db/schema.sql` y las migraciones en `backend/db/migraciones/`.

## 2. Requisitos

JDK 21, Flutter estable (la CI usa 3.47.7), Git y, opcionalmente, Docker (para el escaneo de seguridad y la prueba de backups) y el cliente de PostgreSQL (`pg_dump`, `pg_restore` y `psql`, para los scripts).

## 3. Ejecutar en local

**Backend:**
```bash
cd backend
cp config/application-local.properties.example config/application-local.properties   # poner las credenciales (no se sube a Git)
./mvnw spring-boot:run -Dspring-boot.run.profiles=local
```
La API queda en `http://localhost:8080`, con Swagger en `/swagger-ui/index.html`. Si el puerto 8080 está ocupado, usa `SERVER_PORT=8091`.

**Cargar rutas y paraderos:** `./mvnw spring-boot:run -Dspring-boot.run.profiles=local,carga`.

**Frontend:**
```bash
cd frontend
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://localhost:8080
```
En el emulador de Android, el backend local es `http://10.0.2.2:8080`.

## 4. Configuración (variables de entorno)

| Variable | Obligatoria | Uso |
|---|---|---|
| `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD` | Sí | Conexión a Neon (`sslmode=require`) |
| `JWT_SECRET` | Sí | Firma de los tokens (32+ caracteres aleatorios) |
| `APP_CORS_ALLOWED_ORIGIN_PATTERNS` | En producción | Orígenes permitidos (`https://piuragoo.netlify.app`) |
| `SPRING_PROFILES_ACTIVE` | En producción | `prod`: logs en JSON |
| `MONITOREO_TOKEN` | Opcional | Acceso a `/actuator/metrics` y `/actuator/prometheus` |

Los parámetros de negocio (retención GPS, límites contra abuso, recálculo de congestión, ventana de posiciones) están documentados en `application.properties`.

## 5. API (resumen)

| Método y ruta | Acceso | Descripción |
|---|---|---|
| `POST /api/auth/registro`, `POST /api/auth/login` | Público | Cuenta y JWT |
| `POST /api/usuarios/anonimo` | Público | JWT de pasajero anónimo |
| `GET /api/rutas`, `/api/rutas/{id}`, `/api/rutas/{id}/paraderos` | JWT | Rutas y paraderos en orden |
| `GET /api/rutas/{id}/posiciones` | JWT | Posiciones anónimas recientes y colaboradores activos |
| `GET /api/rutas/{id}/eta?paradero={id}` | JWT | ETA hacia un paradero |
| `GET /api/reportes-gps/eta/{idRuta}` | JWT | ETA de la próxima unidad (REAL o SIMULADO) |
| `POST /api/reportes-gps` | JWT | Reporte GPS del colaborador (con límite de frecuencia) |
| `GET /api/historico-congestion/resumen`, `/ruta/{id}`, `/exportar` | JWT | Congestión y Excel |
| `POST /api/reportes-comunidad` | JWT | Reportar un cambio de ruta o paradero |
| `GET /actuator/health` | Público | Estado UP/DOWN |

Detalle y ejemplos: Swagger UI y `backend/postman/PiuraGo.postman_collection.json`.

## 6. Pruebas

```bash
cd backend && ./mvnw test                                  # unitarias + integración (H2), sin Neon ni Docker
cd frontend && flutter analyze && flutter test
SERVIDOR_URL=postgresql://postgres:clave@localhost:5432 ./scripts/probar_backup_restore.sh   # PostgreSQL de prueba
```
La CI (`.github/workflows/ci.yml`) ejecuta las tres en cada push y Pull Request. Para las pruebas de seguridad (ZAP y OSV-Scanner) ver `docs/seguridad/reporte-pruebas-seguridad.md`.

## 7. Despliegue

1. Merge a `main`, con la CI en verde y al menos una aprobación.
2. Render construye el `Dockerfile` (multi-etapa: JDK para compilar y JRE para ejecutar) y despliega.
3. Si hay migraciones nuevas, se aplican en Neon **antes** del deploy (`ddl-auto=validate`).
4. Frontend web: `flutter build web --release --dart-define=API_URL=https://piurago.onrender.com`; se publica `build/web` en Netlify.
5. Android: `flutter build apk --release --dart-define=API_URL=https://piurago.onrender.com`.
6. Verificar: `./scripts/verificar_salud.sh https://piurago.onrender.com`.
7. Rollback: Render → *Deploys* → *Rollback*.

## 8. Monitoreo y mantenimiento

- **Monitoreo:** Actuator + Micrometer, logs JSON con `requestId` y UptimeRobot. Indicadores y responsables en `docs/monitoreo/plan-monitoreo.md`.
- **Mantenimiento:** backup diario cifrado (`.github/workflows/backup-db.yml`), revisión de salud cada 6 h, retención GPS diaria, recálculo horario de la congestión y Dependabot. Procedimientos de restauración, corrección de errores y actualización de rutas en `docs/mantenimiento/plan-mantenimiento.md`.

## 9. Flujo de trabajo del equipo

Ramas `feature/`, `fix/`, `docs/`, `test/` y `chore/` desde `main`. Commits en español con el formato `tipo(ámbito): descripción`. TDD: primero el commit `test(...)` en rojo y luego `feat(...)` o `fix(...)`. Todo cambio entra por Pull Request con la plantilla del repositorio. Nunca se suben credenciales, `.env`, `application-local.properties` ni respaldos (`backups/`, `*.dump`). Detalle en `CONTRIBUTING.md`.
