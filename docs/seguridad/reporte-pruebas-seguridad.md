# Reporte de pruebas de seguridad de PiuraGo

Cubre las secciones 10.4 y 10.5 del informe final y el Taller de Pruebas de Seguridad: riesgos identificados, herramientas y técnicas aplicadas, resultados y **observaciones levantadas**. Todas las pruebas se pueden repetir con los comandos del final.

- **Fecha de ejecución:** 29 de noviembre de 2026.
- **Versión probada:** rama `fix/backend-seguridad`, que incluye P1 a P6.
- **Entorno:** backend `.jar` (Java 21, Spring Boot 4.2.0) con perfil `prod`, contra PostgreSQL 17 en Docker cargado con `backend/db/schema.sql` y los seeds reales. Se probó **en local y no contra producción**: el escaneo activo envía ataques, y la versión desplegada en Render es anterior a estos cambios.
- **Referencia:** OWASP API Security Top 10 (2023) y OWASP Top 10 (2021).

## 10.4. Identificación de vulnerabilidades y riesgos de seguridad

### Activos que se protegen

1. **Ubicación de los colaboradores** (`reporte_gps`): el dato más sensible; revela por dónde se mueve una persona (RNF-08).
2. **Credenciales**: contraseñas (BCrypt), tokens JWT y el `deviceUuid` de los pasajeros anónimos.
3. **Datos personales**: nombre y correo de los usuarios registrados.
4. **Disponibilidad e integridad** del ETA y del histórico de congestión.
5. **Secretos de infraestructura**: Neon, `JWT_SECRET`, `MONITOREO_TOKEN` y `BACKUP_PASSPHRASE`.

### Riesgos encontrados y estado

| ID | Riesgo o vulnerabilidad | Categoría OWASP | Severidad | Cómo se encontró | Estado |
|---|---|---|---|---|---|
| S-01 | El viaje en vivo enviaba **coordenadas de paraderos como si fueran GPS real**: el backend devolvía un ETA "REAL" falso y ensuciaba el histórico | API8 (integridad de datos) | Alta | Revisión de código | **Corregido** (P1): solo se envía GPS real tras consentimiento y permiso |
| S-02 | **Sin límite de intentos de login**: se podían probar contraseñas por fuerza bruta | API2 (autenticación rota) | Alta | Revisión de código | **Corregido**: bloqueo de 15 min tras 5 fallos por correo o 20 por IP; responde 429 |
| S-03 | **Sin límite de reportes GPS**: un usuario podía inundar la base y falsear la congestión | API4 (consumo de recursos sin límite) | Media | Revisión de código | **Corregido**: un reporte cada 4 s por usuario; responde 429 |
| S-04 | **Sin límite de altas**: se podían crear miles de usuarios anónimos falsos | API4 | Media | Revisión de código | **Corregido**: 20 altas por IP por hora |
| S-05 | El `deviceUuid` (credencial del pasajero anónimo) se generaba con la **hora y `Random()`**, que son predecibles | API2 / A02 (fallas criptográficas) | Media | Revisión de código | **Corregido**: 128 bits de `Random.secure()` |
| S-06 | Faltaban cabeceras de seguridad (CSP, Referrer-Policy, Permissions-Policy) | API8 (configuración insegura) | Baja | Revisión de código | **Corregido** |
| S-07 | Faltaba la cabecera `Cross-Origin-Resource-Policy` | API8 | Baja | **OWASP ZAP**, regla 90004 | **Corregido** y verificado con un segundo escaneo |
| S-08 | Los errores inesperados no se registraban, y un 500 podía exponer detalles internos | API8 / A09 (fallas de registro) | Baja | Revisión de código | **Corregido** (P3): 500 genérico con `requestId` y log `ERROR` |
| S-09 | Los logs podían guardar datos personales | A09 / RNF-08 | Media | Revisión de código | **Corregido** (P3): sin coordenadas, contraseñas ni correos completos; probado |
| S-10 | Las métricas de Actuator quedarían visibles para cualquier usuario con JWT | API3 / API8 | Media | Revisión de código | **Corregido** (P3): solo con `MONITOREO_TOKEN`; health público solo con UP/DOWN |
| S-11 | Los respaldos de la base, como artifacts de un **repositorio público**, los podría descargar cualquiera | A02 / RNF-08 | Alta | Revisión del diseño | **Corregido** (P4): se cifran con AES-256 antes de subirlos |
| S-12 | La contraseña de Neon se compartió por un canal inseguro (chat) | A07 (fallas de identificación) | Alta | Proceso | **Pendiente**: rotarla en Neon (ver `backend/README.md`, "Rotar credenciales") |
| S-13 | **La versión en Render está desactualizada**: `/actuator/health` responde 401, así que UptimeRobot no la puede vigilar | A05 (configuración) | Media | `scripts/verificar_salud.sh` contra producción | **Pendiente**: redesplegar `main` |
| S-14 | Cualquier usuario **registrado** puede lanzar `POST /historico-congestion/recalcular-todas` (operación costosa) | API5 (autorización por función) | Baja | Revisión de código | **Riesgo aceptado** para el piloto: no hay rol de administrador; recomendación abajo |
| S-15 | El registro responde "El email ya está registrado" (permite saber si un correo tiene cuenta) | API2 (enumeración) | Baja | Revisión de código | **Riesgo aceptado**: mitigado por el límite de altas por IP |
| S-16 | No se verifica que el colaborador esté realmente a bordo (reportes falsos) | API8 | Media | Análisis de amenazas | **Fuera del alcance** (N-03 del informe); mitigado en parte por el límite de frecuencia |

### Controles que ya existían y se verificaron

- Contraseñas con **BCrypt** (RNF-03) y JWT firmado con HMAC-SHA; secretos solo en variables de entorno (`PropiedadesSinSecretosTest`).
- API sin estado: CSRF no aplica porque no hay cookies de sesión. CORS solo para los orígenes configurados, nunca `*`.
- **Anonimato** en `/posiciones`: solo latitud, longitud y hora (probado en `FlujoPasajeroIntegracionTest`).
- Validación de entradas con Jakarta Validation y de coordenadas dentro del Perú (`CoordenadasPeru`).
- Consultas JPA parametrizadas, sin SQL concatenado (ZAP no encontró inyección SQL).
- Retención de los reportes GPS a 30 días (RNF-08).

## 10.5. Herramientas y técnicas aplicadas

| Técnica | Herramienta | Qué cubre | Resultado |
|---|---|---|---|
| Pruebas automatizadas de seguridad (caja blanca) | JUnit 5, Mockito, MockMvc, H2 | 401 sin token o con token alterado, 403 por rol, validación, 429 por abuso, cabeceras, anonimato, logs sin datos sensibles | **153/153** pruebas del backend en verde; 2 nuevas del frontend (`device_uuid_test`) |
| Escaneo dinámico (DAST) | **OWASP ZAP** 2.x, `zap-api-scan.py` guiado por el OpenAPI (`/v3/api-docs`), autenticado con un JWT de pasajero | Inyección (SQL, comandos, XSS, XXE, SSTI), traversal, Log4Shell/Spring4Shell, fugas de información, cabeceras | 1.er escaneo: **119 PASS, 0 FAIL, 1 WARN** (S-07). 2.º escaneo, después de corregir: **120 PASS, 0 FAIL, 0 WARN** |
| Análisis de dependencias (SCA) | **OSV-Scanner** (Google, base OSV.dev) sobre un **SBOM CycloneDX** generado con `cyclonedx-maven-plugin` | 135 paquetes Maven de ejecución (con transitivos) y 100 paquetes de Flutter | **0 vulnerabilidades conocidas** |
| Vigilancia continua de dependencias | **Dependabot** | PRs semanales con versiones nuevas y alertas de seguridad | Activo en el repositorio |
| Análisis estático de scripts y pipelines | **ShellCheck**, **actionlint** | Errores en scripts de backup y en workflows | Sin observaciones |
| Revisión de código y modelado de amenazas | Manual, OWASP API Top 10 | Lógica de negocio que los escáneres no ven (S-01, S-05, S-11, S-14) | Ver tabla 10.4 |
| Verificación en producción | `scripts/verificar_salud.sh` | Health, protección de métricas | Detectó S-13 |

### Por qué OSV-Scanner en lugar de OWASP Dependency-Check

El plan (WBS 4.2.3) mencionaba OWASP Dependency-Check. Sin una clave de la NVD, esa herramienta tarda horas en descargar su base, y la NVD limita las consultas. OSV-Scanner hace el mismo análisis (SCA) contra la base abierta OSV.dev, que agrega la NVD, los GitHub Security Advisories y otras fuentes. Además es gratuito, rápido y no necesita claves. El SBOM de CycloneDX asegura que se revisan **todas** las dependencias con su versión exacta, incluidas las transitivas. Un primer intento leyendo solo el `pom.xml` encontró apenas 19 paquetes, por eso se cambió al SBOM.

### Resultados de OWASP ZAP

- **Primer escaneo** (`zap/zap-1-antes.html`): 119 reglas superadas, 0 fallos, 1 advertencia: *Cross-Origin-Resource-Policy Header Missing* (regla 90004) en 8 URLs.
- **Corrección** con TDD: el commit `test(backend)` agrega la cabecera esperada a `ProteccionAbusoIntegracionTest` (en rojo) y el commit `fix(backend)` agrega `Cross-Origin-Resource-Policy: same-origin` en `SecurityConfig` (en verde).
- **Segundo escaneo** (`zap/zap-2-despues.html`): **120 reglas superadas, 0 fallos y 0 advertencias.** La observación quedó levantada.

Reglas relevantes superadas: SQL Injection (incluida la de PostgreSQL basada en tiempo), XSS reflejado, persistente y DOM, Remote OS Command Injection, Path Traversal, XXE, Server Side Template Injection, Log4Shell, Spring4Shell, Spring Actuator Information Leak, Application Error Disclosure y .env Information Leak.

## Recomendaciones (riesgo residual)

1. **Rotar la contraseña de Neon y el `JWT_SECRET`** antes de la entrega (S-12).
2. **Redesplegar `main` en Render** con `SPRING_PROFILES_ACTIVE=prod` y `MONITOREO_TOKEN` (S-13), y volver a correr `verificar_salud.sh`.
3. Crear un rol `ADMIN` para el recálculo de congestión cuando haya administración (S-14).
4. Si se usan varias instancias del backend, llevar los contadores contra abuso a un almacén compartido (hoy viven en memoria, lo que basta para una sola instancia).
5. Repetir ZAP y OSV-Scanner antes de cada entrega y después de los PRs de Dependabot.

## Cómo repetir las pruebas

```bash
# Pruebas automatizadas (incluyen las de seguridad), sin Neon ni Docker
cd backend && ./mvnw test

# Dependencias: SBOM + OSV-Scanner (requiere Docker)
cd backend && ./mvnw -q org.cyclonedx:cyclonedx-maven-plugin:2.9.1:makeBom -DincludeTestScope=false -DoutputFormat=json -DoutputName=bom
docker run --rm -v "$PWD/..:/src:ro" ghcr.io/google/osv-scanner:latest scan source \
  --lockfile /src/backend/target/bom.json --lockfile /src/frontend/pubspec.lock

# OWASP ZAP contra el backend corriendo en local (puerto 8091 en este ejemplo)
TOKEN=$(curl -s -X POST http://localhost:8091/api/usuarios/anonimo -H 'Content-Type: application/json' \
  -d '{"deviceUuid":"zap-escaneo-0123456789abcdef"}' | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
docker run --rm -e ZAP_AUTH_HEADER=Authorization -e "ZAP_AUTH_HEADER_VALUE=Bearer $TOKEN" \
  -e ZAP_AUTH_HEADER_SITE=host.docker.internal -v "$PWD/docs/seguridad/zap:/zap/wrk:rw" \
  zaproxy/zap-stable zap-api-scan.py -t http://host.docker.internal:8091/v3/api-docs -f openapi \
  -r zap.html -w zap.md -J zap.json -I
```

## Verificación final

| Prueba | Resultado |
|---|---|
| `./mvnw test` (backend) | 153 pruebas, 0 fallos, 0 errores |
| Pruebas del frontend relacionadas (`device_uuid_test`, `auth_service_test`, `sesion_persistente_test`) | 17 en verde |
| OWASP ZAP API Scan, segundo escaneo | 120 PASS, 0 FAIL, 0 WARN |
| OSV-Scanner (235 paquetes) | 0 vulnerabilidades conocidas |
| ShellCheck y actionlint | Sin observaciones |

## Evidencias en esta carpeta

- `zap/zap-1-antes.{html,md,json}` y `zap/zap-2-despues.{html,md,json}`: reportes de OWASP ZAP.
- `dependencias/osv-scanner.txt`: resultado de OSV-Scanner.
- `dependencias/sbom-backend.cdx.json`: inventario de dependencias del backend (CycloneDX).
- Pruebas: `backend/src/test/java/.../integracion/SeguridadApiIntegracionTest.java`, `ProteccionAbusoIntegracionTest.java`, `MonitoreoIntegracionTest.java` y `service/impl/ProteccionAbusoServiceImplTest.java`.
