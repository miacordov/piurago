package com.piuragopiura.piuragopiura_backend.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.lang.NonNull;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;

/**
 * Acceso de herramientas de monitoreo (Grafana, un script, el equipo) a
 * /actuator/metrics, /actuator/prometheus y /actuator/info con un token fijo
 * (variable de entorno MONITOREO_TOKEN), sin necesitar un JWT que vence en 24 h.
 *
 * Solo actúa en /actuator/**. Si el token no está configurado (o es corto),
 * nadie entra por esta vía: el valor por defecto es seguro. La comparación es
 * de tiempo constante para no filtrar el token por tiempos de respuesta.
 *
 * No es un @Component a propósito: se crea en SecurityConfig para que corra
 * solo dentro de la cadena de Spring Security (igual que JwtAuthFilter).
 */
public class MonitoreoTokenFilter extends OncePerRequestFilter {

    public static final String ROL = "ROLE_MONITOREO";
    static final int LARGO_MINIMO = 24;

    private final byte[] token;

    public MonitoreoTokenFilter(String token) {
        this.token = token != null && token.length() >= LARGO_MINIMO
                ? token.getBytes(StandardCharsets.UTF_8)
                : null;
    }

    public boolean estaConfigurado() {
        return token != null;
    }

    @Override
    protected boolean shouldNotFilter(@NonNull HttpServletRequest request) {
        return token == null || !request.getRequestURI().startsWith("/actuator/");
    }

    @Override
    protected void doFilterInternal(@NonNull HttpServletRequest request,
                                    @NonNull HttpServletResponse response,
                                    @NonNull FilterChain filterChain) throws ServletException, IOException {
        String header = request.getHeader("Authorization");
        if (header != null && header.startsWith("Bearer ")) {
            byte[] recibido = header.substring(7).getBytes(StandardCharsets.UTF_8);
            if (MessageDigest.isEqual(token, recibido)) {
                SecurityContextHolder.getContext().setAuthentication(
                        new UsernamePasswordAuthenticationToken(
                                "monitoreo", null, List.of(new SimpleGrantedAuthority(ROL))));
            }
        }
        filterChain.doFilter(request, response);
    }
}
