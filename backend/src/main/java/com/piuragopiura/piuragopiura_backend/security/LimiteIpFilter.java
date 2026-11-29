package com.piuragopiura.piuragopiura_backend.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;

/**
 * Corta con 429 (y Retry-After) las peticiones que superan el límite por IP en el
 * alta anónima (POST /api/usuarios/anonimo) y la autenticación (/api/auth/**). La
 * IP real detrás de Render llega por X-Forwarded-For; con
 * server.forward-headers-strategy=native, Tomcat la resuelve en
 * request.getRemoteAddr() leyendo el encabezado de derecha a izquierda y solo si
 * quien conecta es un proxy interno. Con "framework" se tomaría el primer valor,
 * que lo escribe el cliente: cualquiera podría saltarse el límite.
 */
@Component
public class LimiteIpFilter extends OncePerRequestFilter {

    private final LimitadorPorIp limitador;

    public LimiteIpFilter(LimitadorPorIp limitador) {
        this.limitador = limitador;
    }

    @Override
    protected boolean shouldNotFilter(HttpServletRequest request) {
        if (!"POST".equalsIgnoreCase(request.getMethod())) {
            return true;
        }
        String path = request.getRequestURI();
        return !("/api/usuarios/anonimo".equals(path) || path.startsWith("/api/auth/"));
    }

    @Override
    protected void doFilterInternal(HttpServletRequest request, HttpServletResponse response,
                                    FilterChain filterChain) throws ServletException, IOException {
        LimitadorPorIp.Resultado resultado = limitador.evaluar(request.getRemoteAddr());
        if (!resultado.permitido()) {
            response.setStatus(HttpStatus.TOO_MANY_REQUESTS.value());
            response.setHeader(HttpHeaders.RETRY_AFTER, String.valueOf(resultado.retryAfterSegundos()));
            response.setContentType(MediaType.APPLICATION_JSON_VALUE);
            response.getWriter().write("{\"error\":\"Demasiadas peticiones desde tu IP. Esperá "
                    + resultado.retryAfterSegundos() + " s.\"}");
            return;
        }
        filterChain.doFilter(request, response);
    }
}
