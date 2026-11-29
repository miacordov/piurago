# Plan de monitoreo de PiuraGo

Este documento cubre la sección 12 del informe final: qué se monitorea, cómo se registran los eventos, con qué indicadores, cada cuánto se revisan y quién lo hace. Todo usa herramientas gratuitas: **Spring Boot Actuator + Micrometer** (métricas), **Logback** (logs), **UptimeRobot** (disponibilidad y tiempo de respuesta) y el panel de **Render** (logs y CPU/memoria del contenedor).

## 12.1. Aspectos que requieren monitoreo

| Aspecto | Por qué importa en PiuraGo | Cómo se observa |
|---|---|---|
| Disponibilidad del backend | Sin API no hay rutas, ETA ni GPS colaborativo. En el plan gratuito, Render duerme el servicio tras 15 min sin tráfico | UptimeRobot consulta `GET /actuator/health` cada 5 min |
| Tiempo de respuesta de la API | El mapa hace polling cada 15 s; respuestas lentas se notan en la app | `http.server.requests` (p50, p95, p99) en `/actuator/prometheus`, y el tiempo de UptimeRobot |
| Errores de la API | Un 5xx es un fallo nuestro; muchos 4xx pueden ser un cliente roto o un ataque | Logs `ERROR`/`WARN` del `RegistroPeticionesFilter` y `http.server.requests{status=...}` |
| Actividad colaborativa | Es el valor del proyecto: sin colaboradores el ETA es SIMULADO | `piurago.reportes.gps`, `piurago.colaboradores.activos` |
| Calidad del ETA | Qué parte de las consultas se responde con datos reales | `piurago.eta.consultas{origen=REAL|SIMULADO}` |
| Seguridad de acceso | Picos de logins fallidos pueden indicar fuerza bruta | `piurago.auth.login{resultado=fallido}` y logs `WARN Login fallido para a***@dominio` |
| Base de datos (Neon) | Límite de almacenamiento del plan gratuito y conexiones | Pool `hikaricp.connections.*` en métricas; tamaño en el panel de Neon |
| Tareas programadas | Retención de reportes GPS (03:30) y recálculo de congestión (cada hora) | Logs `INFO Retención GPS: N reportes antiguos borrados` y `WARN` si fallan |
| Recursos del servidor | Render gratuito tiene 512 MB de RAM | `jvm.memory.used`, `process.cpu.usage` y el panel Metrics de Render |

## 12.2. Registro de eventos (logs)

Implementado en `backend/src/main/resources/logback-spring.xml` y el paquete `monitoreo`.

**Formato.**
- **Producción (perfil `prod`, en Render):** JSON estructurado en formato ECS (Elastic Common Schema), una línea por evento, con `@timestamp`, `log.level`, `log.logger`, `message` y `requestId`. Ejemplo real:
  ```json
  {"@timestamp":"2026-11-29T16:04:08.099Z","log":{"level":"WARN","logger":"com.piuragopiura.piuragopiura_backend.monitoreo.RegistroPeticionesFilter"},"service":{"name":"piuragopiura-backend"},"message":"HTTP GET /api/rutas -> 401 (183 ms)","requestId":"eadc0549-ef62-464b-80a0-8c90ad373935","ecs":{"version":"8.11"}}
  ```
- **Local y pruebas:** texto legible en UTF-8, en consola y en un archivo diario `logs/piuragopiura-backend-AAAA-MM-DD.log` (se guardan 14 días):
  ```
  2026-11-29 11:04:08.099 WARN  [main] [eadc0549-...] c.p.p.monitoreo.RegistroPeticionesFilter - HTTP GET /api/rutas -> 401 (183 ms)
  ```

**requestId.** `RegistroPeticionesFilter` asigna un id a cada petición. Lo pone en todas las líneas de log de esa petición y en la cabecera `X-Request-Id` de la respuesta. Si un usuario reporta un error, el `requestId` que le devuelve la API (también viene en el cuerpo de los errores 500) permite encontrar todas las líneas relacionadas. Un id enviado por el cliente se respeta solo si tiene letras, números y guiones (8 a 64), para evitar que alguien inyecte líneas falsas en el log.

**Niveles.**

| Nivel | Cuándo | Ejemplos |
|---|---|---|
| `ERROR` | Fallo inesperado (respuesta 5xx), con la traza | `Error inesperado`, `HTTP POST /api/reportes-gps -> 500` |
| `WARN` | Algo rechazado o que no pudo completarse | `HTTP GET /api/rutas -> 401`, `Login fallido para a***@gmail.com`, `Validación fallida en los campos [email]`, `No se pudieron borrar los reportes GPS antiguos` |
| `INFO` | Eventos de negocio y cada petición correcta | `HTTP GET /api/rutas -> 200 (35 ms)`, `Usuario registrado id=12`, `ETA REAL ruta 3: 4.2 min al paradero 17`, `Retención GPS: 120 reportes antiguos borrados` |
| `DEBUG` | Detalle para desarrollo (apagado en `prod`) | `Reporte GPS recibido ruta=3`, health de UptimeRobot |

**Privacidad en los logs (RNF-08).** No se registran coordenadas GPS, contraseñas, tokens, cuerpos de petición ni query strings. Los correos se enmascaran (`a***@gmail.com`) con `DatosSensibles`. Los usuarios aparecen solo por su id interno. Las pruebas de `MonitoreoIntegracionTest` verifican que ni las coordenadas ni el correo completo ni la contraseña lleguen al log.

## 12.3. Plan de monitoreo: indicadores, frecuencia y responsables

### Herramientas configuradas

1. **Spring Boot Actuator + Micrometer.** Endpoints:
   - `GET /actuator/health`: público, responde solo `{"status":"UP"}`.
   - `GET /actuator/metrics` y `GET /actuator/prometheus`: protegidos con el token de monitoreo (`Authorization: Bearer <MONITOREO_TOKEN>`). Sin el token responden 401; con un JWT de pasajero, 403.
2. **UptimeRobot (plan gratuito).** Monitor HTTP(s) a `https://piurago.onrender.com/actuator/health` cada 5 minutos, con alerta por correo al equipo si cae. Además mantiene despierto el servicio de Render.
3. **Panel de Render.** Logs en vivo (filtrables por texto, por ejemplo un `requestId` o `"level":"ERROR"`) y gráficos de CPU y memoria.
4. **Opcional: Grafana Cloud (plan gratuito).** Puede leer `/actuator/prometheus` con el token como *bearer token* para tener tableros. No es imprescindible para el piloto.

### Indicadores

| # | Indicador | Fuente | Umbral de alerta | Frecuencia de revisión | Responsable (propuesto) |
|---|---|---|---|---|---|
| 1 | Disponibilidad mensual | UptimeRobot | < 99 % en el mes, o caída > 10 min | Alerta inmediata; revisión semanal | Yolanda Castro (despliegue) |
| 2 | Tiempo de respuesta p95 de la API | `http_server_requests_seconds` (p95) | > 1,5 s sostenido | Semanal | Yolanda Castro |
| 3 | Tasa de errores 5xx | `http_server_requests_seconds_count{status=~"5.."}` y logs `ERROR` | > 1 % de las peticiones o cualquier `ERROR` repetido | Diaria durante el piloto | Mia Córdova (backend) |
| 4 | Logins fallidos | `piurago_auth_login_total{resultado="fallido"}` y logs `WARN Login fallido` | > 20 por hora o muchos sobre el mismo correo enmascarado | Diaria | Iván Quezada (seguridad) |
| 5 | Reportes GPS recibidos | `piurago_reportes_gps_total` | 0 en horas punta (07:00–09:00, 17:00–19:00) | Diaria | Ivan Zapata (GPS) |
| 6 | Colaboradores activos | `piurago_colaboradores_activos` | 0 en horas punta varios días seguidos | Diaria | Ivan Zapata |
| 7 | Proporción de ETA REAL | `piurago_eta_consultas_total{origen="REAL"}` / total | < 10 % en horas punta: hay que impulsar la colaboración | Semanal | Mia Córdova |
| 8 | Tareas programadas | Logs `Retención GPS` (03:30) y recálculo de congestión (cada hora) | Un `WARN` de la tarea o ausencia del log diario | Semanal | Leyter Alama (BD) |
| 9 | Almacenamiento de Neon | Panel de Neon | > 80 % del límite del plan gratuito | Semanal | Leyter Alama |
| 10 | Memoria del contenedor | `jvm_memory_used_bytes` y panel de Render | > 85 % de 512 MB sostenido | Semanal | Yolanda Castro |

> Los responsables siguen los roles de la Tabla 9 del informe. El equipo debe confirmarlos.

### Procedimiento ante una alerta

1. **Confirmar**: abrir `/actuator/health` y los logs de Render del momento de la alerta.
2. **Ubicar**: filtrar los logs por `"level":"ERROR"` o por el `requestId` reportado.
3. **Clasificar**: caída de Render o Neon (esperar o reiniciar el servicio), error de código (abrir un issue con la etiqueta `bug` y el `requestId`) o ataque (revisar los logins fallidos y rotar `JWT_SECRET` si hace falta).
4. **Registrar** el incidente y la solución en el issue (alimenta el plan de mantenimiento, sección 13).

## 12.4. Evidencias del monitoreo

Para el informe y la sustentación, capturar:

1. **UptimeRobot**: el monitor en verde con el gráfico de tiempo de respuesta y el % de disponibilidad.
2. **Health**: `https://piurago.onrender.com/actuator/health` → `{"status":"UP"}`.
3. **Seguridad de las métricas**: `curl -i https://piurago.onrender.com/actuator/metrics` → `401`.
4. **Métricas con token**:
   ```bash
   curl -H "Authorization: Bearer $MONITOREO_TOKEN" https://piurago.onrender.com/actuator/metrics/piurago.colaboradores.activos
   curl -H "Authorization: Bearer $MONITOREO_TOKEN" https://piurago.onrender.com/actuator/prometheus | grep piurago_
   ```
5. **Logs JSON en Render** con el `requestId`, y la misma id en la cabecera `X-Request-Id` de la respuesta (pestaña Network del navegador).
6. **Pruebas automatizadas** del monitoreo: `MonitoreoIntegracionTest`, `LogbackConfiguracionTest`, `DatosSensiblesTest` y `GlobalExceptionHandlerTest` en verde (`./mvnw test`).

## Configuración en Render (una sola vez)

| Variable | Valor |
|---|---|
| `SPRING_PROFILES_ACTIVE` | `prod` |
| `MONITOREO_TOKEN` | Aleatorio de 24 o más caracteres (`openssl rand -hex 24`); se comparte solo por un canal privado |
