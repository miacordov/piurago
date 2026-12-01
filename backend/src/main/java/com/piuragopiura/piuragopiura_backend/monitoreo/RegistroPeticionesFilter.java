package com.piuragopiura.piuragopiura_backend.monitoreo;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.slf4j.MDC;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.lang.NonNull;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.util.UUID;
import java.util.regex.Pattern;

/**
 * Registro de cada petición HTTP (monitoreo, sección 12.2).
 *
 * <ul>
 *   <li>Asigna un requestId: lo pone en el MDC (todas las líneas de log de la
 *       petición lo llevan) y en la cabecera X-Request-Id de la respuesta, para
 *       que un error que ve el usuario se pueda buscar en los logs.</li>
 *   <li>Al terminar registra método, ruta, estado y duración con el nivel
 *       según el resultado: INFO (2xx/3xx), WARN (4xx), ERROR (5xx). El health
 *       de UptimeRobot va en DEBUG para no llenar el log.</li>
 * </ul>
 *
 * No registra la query string ni el cuerpo: ahí pueden ir datos personales o
 * coordenadas. Corre antes que Spring Security para registrar también los 401.
 */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE)
public class RegistroPeticionesFilter extends OncePerRequestFilter {

    public static final String CABECERA = "X-Request-Id";
    public static final String CLAVE_MDC = "requestId";

    private static final Logger log = LoggerFactory.getLogger(RegistroPeticionesFilter.class);

    /** Solo letras, números y guiones: así no se pueden inyectar líneas falsas en el log. */
    private static final Pattern ID_VALIDO = Pattern.compile("[A-Za-z0-9-]{8,64}");

    @Override
    protected void doFilterInternal(@NonNull HttpServletRequest request,
                                    @NonNull HttpServletResponse response,
                                    @NonNull FilterChain filterChain) throws ServletException, IOException {
        String requestId = idDe(request.getHeader(CABECERA));
        MDC.put(CLAVE_MDC, requestId);
        response.setHeader(CABECERA, requestId);
        long inicio = System.nanoTime();
        int estado = HttpServletResponse.SC_INTERNAL_SERVER_ERROR;
        try {
            filterChain.doFilter(request, response);
            estado = response.getStatus();
        } finally {
            long ms = (System.nanoTime() - inicio) / 1_000_000;
            registrar(request.getMethod(), request.getRequestURI(), estado, ms);
            MDC.remove(CLAVE_MDC);
        }
    }

    static String idDe(String delCliente) {
        if (delCliente != null && ID_VALIDO.matcher(delCliente).matches()) {
            return delCliente;
        }
        return UUID.randomUUID().toString();
    }

    private static void registrar(String metodo, String ruta, int estado, long ms) {
        String formato = "HTTP {} {} -> {} ({} ms)";
        if (estado >= 500) {
            log.error(formato, metodo, ruta, estado, ms);
        } else if (estado >= 400) {
            log.warn(formato, metodo, ruta, estado, ms);
        } else if (ruta.startsWith("/actuator/health")) {
            log.debug(formato, metodo, ruta, estado, ms);
        } else {
            log.info(formato, metodo, ruta, estado, ms);
        }
    }
}
