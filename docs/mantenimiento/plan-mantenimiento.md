# Plan de mantenimiento de PiuraGo

Cubre la sección 13 del informe final: actividades de mantenimiento preventivo y correctivo, el procedimiento para actualizar y corregir errores, y el plan con su frecuencia y responsables. Todo lo automatizado usa herramientas gratuitas: **tareas `@Scheduled` de Spring**, **GitHub Actions** (cron), **Dependabot**, **pg_dump/pg_restore** y **Neon**.

## Qué está automatizado

### Tareas programadas (cron)

| Tarea | Dónde corre | Cuándo | Qué hace | Evidencia |
|---|---|---|---|---|
| Retención de reportes GPS | Backend, `RetencionGpsProgramada` (`@Scheduled`) | Todos los días, 03:30 de Lima (`piurago.gps.retencion-cron=0 30 3 * * *`) | Borra los reportes GPS de más de 30 días (RNF-08). Ver `docs/retencion-reportes-gps.md` | Log `INFO Retención GPS: N reportes antiguos borrados`; `WARN` si falla |
| Recálculo de congestión | Backend, `RecalculoCongestionProgramado` (`@Scheduled`) | Cada hora (2 min después de arrancar) | Recalcula el histórico de "horas calientes" de todas las rutas | Logs del recálculo |
| Backup de la base | GitHub Actions, `.github/workflows/backup-db.yml` | Todos los días, 03:00 de Lima (`0 8 * * *` UTC), y a mano con *Run workflow* | `scripts/backup_db.sh` + cifrado AES-256; se guarda 7 días como artifact | Pestaña Actions → "Backup diario de la base" |
| Salud del backend | GitHub Actions, `.github/workflows/salud-backend.yml` | Cada 6 horas | `scripts/verificar_salud.sh`: health UP, métricas protegidas, métricas de negocio | Pestaña Actions → "Salud del backend" (correo si falla) |
| Actualización de dependencias | Dependabot, `.github/dependabot.yml` | Lunes (Maven y pub), mensual (Actions) | Abre PRs con versiones nuevas, incluidas las de seguridad | PRs de Dependabot |
| Pruebas en cada cambio | GitHub Actions, `.github/workflows/ci.yml` | Cada push y PR | Backend (141 pruebas), frontend (`flutter analyze` + pruebas) y prueba de backup/restauración | Checks del PR |

> Los workflows con `schedule` solo se activan cuando están en la rama `main`.

### Scripts (`scripts/`)

| Script | Para qué | Uso |
|---|---|---|
| `backup_db.sh` | Respaldo con `pg_dump` (formato custom comprimido), verificación de que se puede leer y trae las tablas principales, checksum SHA-256 y borrado de respaldos locales viejos | `DATABASE_URL='postgresql://...' ./scripts/backup_db.sh [carpeta] [días]` |
| `restaurar_db.sh` | Restauración con `pg_restore` en **una sola transacción** (si falla, la base queda igual). Verifica el checksum y exige `--confirmar` | `DESTINO_DATABASE_URL='postgresql://...' ./scripts/restaurar_db.sh archivo.dump --confirmar` |
| `verificar_salud.sh` | Health con reintentos (Render despierta en ~1 min), tiempo de respuesta, métricas protegidas y métricas de negocio con `MONITOREO_TOKEN` | `./scripts/verificar_salud.sh https://piurago.onrender.com` |
| `probar_backup_restore.sh` | Prueba de punta a punta de los dos primeros contra un PostgreSQL de prueba: respaldo → restauración en otra base → comparación de filas y contenido; además comprueba que se rechace un respaldo dañado. **Se niega a correr contra Neon** | `SERVIDOR_URL='postgresql://postgres:clave@localhost:5432' ./scripts/probar_backup_restore.sh` |

Los scripts pasan ShellCheck sin observaciones, y los workflows pasan actionlint.

## 13.1. Actividades de mantenimiento preventivo y correctivo

### Preventivo (evitar que algo falle)

| Actividad | Por qué |
|---|---|
| Backup diario cifrado de Neon y prueba mensual de restauración | Un respaldo que nunca se restauró no está comprobado |
| Retención automática de reportes GPS (30 días) | Privacidad (RNF-08) y no superar el almacenamiento gratuito de Neon |
| Recálculo horario de la congestión | El dashboard siempre refleja las últimas cuatro semanas |
| Revisión y merge de los PRs de Dependabot | Corregir vulnerabilidades conocidas de librerías (OWASP A06) |
| Revisión de salud cada 6 h y de los indicadores del plan de monitoreo | Detectar caídas o degradación antes que los usuarios |
| Rotación de credenciales (`JWT_SECRET`, contraseña de Neon, `MONITOREO_TOKEN`, `BACKUP_PASSPHRASE`) | Cada semestre, o de inmediato si una se expuso (ver `backend/README.md`, "Rotar credenciales") |
| Actualización de rutas y paraderos | En Piura las rutas cambian por cierres de avenidas |
| Revisión de los reportes de la comunidad ("Reportar un cambio") | Fuente de cambios de rutas y paraderos |

### Correctivo (reparar algo que falló)

| Situación | Cómo se atiende |
|---|---|
| Error en la API (5xx) | Buscar el `requestId` en los logs de Render, reproducir con una prueba que falle, corregir (procedimiento 13.4) |
| Backend caído | Revisar Render (deploy fallido, memoria) y Neon (pausa, límite); reiniciar el servicio o volver al deploy anterior |
| Datos dañados o borrados por error | Restaurar el último backup en una rama de Neon, verificar y cambiar la app a esa rama (procedimiento de restauración) |
| Vulnerabilidad en una dependencia | Aplicar el PR de Dependabot o subir la versión a mano, con las pruebas en verde |
| Credencial expuesta | Rotarla de inmediato y redesplegar |
| Ruta o paradero incorrecto | Corregir el seed y volver a cargarlo con el perfil `carga` |

## 13.4. Procedimiento para la actualización y corrección de errores

Sigue `CONTRIBUTING.md` (Feature Branch Workflow, `main` protegida, TDD).

1. **Registrar**: crear un issue con lo que pasó, el `requestId` si lo hay y cómo reproducirlo. Etiqueta `bug` (correctivo) o `mejora` (evolutivo).
2. **Rama**: desde `main` actualizada, `git switch -c fix/<descripcion>` (o `feature/`, `chore/`).
3. **Prueba que falla (rojo)**: escribir la prueba que reproduce el error y hacer el commit `test(ámbito): ...`.
4. **Corrección (verde)**: el cambio mínimo que la hace pasar; luego refactorizar. Commit `fix(ámbito): ...`.
5. **Verificar en local**: `cd backend && ./mvnw test` y/o `cd frontend && flutter analyze && flutter test`.
6. **Pull Request**: con la plantilla del repo (cómo se probó, revisión de seguridad). La CI debe pasar y al menos un integrante debe aprobar.
7. **Merge y despliegue**: al fusionar en `main`, Render vuelve a construir la imagen con el `Dockerfile` y la despliega. Si el cambio trae una migración (`backend/db/migraciones/`), se aplica **antes** del deploy (con `ddl-auto=validate`, sin la tabla nueva el backend no arranca).
8. **Verificar en producción**: `./scripts/verificar_salud.sh` y una prueba manual del flujo afectado.
9. **Si algo sale mal (rollback)**: en Render → *Deploys* → elegir el deploy anterior → *Rollback*. Luego revertir el merge en Git con `git revert` y un PR, y volver al paso 3.
10. **Cerrar** el issue con el enlace al PR.

### Procedimiento de restauración de un backup

1. En GitHub → *Actions* → "Backup diario de la base" → la ejecución deseada → descargar el artifact `piurago-backup-N`.
2. Descifrar (pide la `BACKUP_PASSPHRASE`):
   ```bash
   gpg --output piurago_AAAAMMDD_HHMMSS.dump --decrypt piurago_AAAAMMDD_HHMMSS.dump.gpg
   ```
3. En Neon, crear una **rama** nueva (Branches → Create branch) y copiar su cadena de conexión.
4. Restaurar en esa rama y revisar el conteo de filas que imprime el script:
   ```bash
   DESTINO_DATABASE_URL='postgresql://...rama...' ./scripts/restaurar_db.sh piurago_AAAAMMDD_HHMMSS.dump --confirmar
   ```
5. Si los datos están bien, cambiar `SPRING_DATASOURCE_URL` en Render por la rama restaurada (o restaurar sobre la principal con el mismo comando).
6. Además del backup propio, Neon guarda un historial para restaurar a un momento anterior (*point-in-time restore*) dentro de la ventana que permita el plan gratuito. Revisar el límite vigente en el panel de Neon.

### Procedimiento de actualización de rutas y paraderos

1. Editar o agregar el seed en `backend/db/seeds/` (los datos fuente están en `docs/datos/`).
2. Probarlo con `./scripts/probar_backup_restore.sh` o en una rama de Neon.
3. PR y merge.
4. Antes, hacer un backup manual (*Run workflow* en "Backup diario de la base").
5. Cargar con el perfil `carga`: `./mvnw spring-boot:run -Dspring-boot.run.profiles=local,carga`.

## 13.5. Plan de mantenimiento: actividades, frecuencia y responsables

| Actividad | Tipo | Frecuencia | Herramienta | Responsable (propuesto) |
|---|---|---|---|---|
| Backup de la base | Preventivo, automático | Diario 03:00 | GitHub Actions + `backup_db.sh` | Leyter Alama (BD) revisa que esté en verde |
| Prueba de restauración en una rama de Neon | Preventivo | Mensual | `restaurar_db.sh` | Leyter Alama |
| Retención de reportes GPS | Preventivo, automático | Diario 03:30 | `@Scheduled` | Ivan Zapata (GPS) revisa el log semanalmente |
| Recálculo de congestión | Preventivo, automático | Cada hora | `@Scheduled` | Mia Córdova (ETA y congestión) |
| Revisión de salud | Preventivo, automático | Cada 6 h + UptimeRobot cada 5 min | `verificar_salud.sh`, UptimeRobot | Yolanda Castro (despliegue) |
| Revisión de PRs de Dependabot | Preventivo | Semanal (lunes) | Dependabot + CI | Iván Quezada (seguridad) |
| Rotación de credenciales | Preventivo | Semestral o ante exposición | Render, Neon, GitHub Secrets | Yolanda Castro (con quien administra Neon) |
| Actualización de rutas y paraderos | Evolutivo | Cuando cambie una ruta / mensual | Seeds + perfil `carga` | Leyter Alama |
| Revisión de reportes de la comunidad | Evolutivo | Semanal | Tabla `reporte_comunidad` | Leyter Alama |
| Corrección de errores | Correctivo | Ante cada incidente | Issues, procedimiento 13.4 | Quien tenga el módulo afectado (Tabla 9) |
| Revisión del plan de monitoreo | Preventivo | Semanal | `docs/monitoreo/plan-monitoreo.md` | Todo el equipo |

> Los responsables siguen los roles de la Tabla 9 del informe. El equipo debe confirmarlos.

## Configuración pendiente (una sola vez)

En GitHub → *Settings* → *Secrets and variables* → *Actions*:

| Secreto | Valor | Quién lo carga |
|---|---|---|
| `NEON_DATABASE_URL` | Cadena de conexión de Neon en formato `postgresql://usuario:clave@host/neondb?sslmode=require` (la que muestra Neon en *Connect*, no la JDBC) | Quien administra Neon |
| `BACKUP_PASSPHRASE` | Frase aleatoria de 20 o más caracteres (`openssl rand -base64 32`); guardarla en un gestor de contraseñas: sin ella no se pueden leer los respaldos | Quien administra Neon |
| `MONITOREO_TOKEN` | El mismo valor configurado en Render (opcional) | Encargada del despliegue |
