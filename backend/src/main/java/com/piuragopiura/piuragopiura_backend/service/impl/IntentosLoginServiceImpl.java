package com.piuragopiura.piuragopiura_backend.service.impl;

import com.google.common.base.Ticker;
import com.google.common.cache.Cache;
import com.google.common.cache.CacheBuilder;
import com.piuragopiura.piuragopiura_backend.exception.LimiteFrecuenciaException;
import com.piuragopiura.piuragopiura_backend.service.IntentosLoginService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.util.Locale;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Cuenta los logins fallidos por correo con una caché de Google Guava (la misma
 * librería de la caché del ETA): cada contador vence solo al terminar la
 * ventana, sin tareas de limpieza. Vive en memoria, lo que basta para una sola
 * instancia del backend en Render.
 */
@Service
public class IntentosLoginServiceImpl implements IntentosLoginService {

    private final int maxFallos;
    private final Duration ventana;
    private final Cache<String, AtomicInteger> fallosPorCorreo;

    @Autowired
    public IntentosLoginServiceImpl(
            @Value("${piurago.seguridad.login-max-fallos:5}") int maxFallos,
            @Value("${piurago.seguridad.login-ventana-minutos:15}") long ventanaMinutos) {
        this(maxFallos, ventanaMinutos, Ticker.systemTicker());
    }

    IntentosLoginServiceImpl(int maxFallos, long ventanaMinutos, Ticker reloj) {
        this.maxFallos = maxFallos;
        this.ventana = Duration.ofMinutes(ventanaMinutos);
        this.fallosPorCorreo = CacheBuilder.newBuilder()
                .ticker(reloj)
                .expireAfterWrite(ventana)
                .maximumSize(100_000)
                .build();
    }

    private static String normalizar(String email) {
        return email == null ? "" : email.trim().toLowerCase(Locale.ROOT);
    }

    @Override
    public void verificar(String email) {
        AtomicInteger fallos = fallosPorCorreo.getIfPresent(normalizar(email));
        if (fallos != null && fallos.get() >= maxFallos) {
            throw new LimiteFrecuenciaException(
                    "Demasiados intentos de inicio de sesión. Vuelve a intentarlo más tarde.",
                    (int) ventana.toSeconds());
        }
    }

    @Override
    public void registrarFallo(String email) {
        fallosPorCorreo.asMap()
                .computeIfAbsent(normalizar(email), k -> new AtomicInteger())
                .incrementAndGet();
    }

    @Override
    public void registrarExito(String email) {
        fallosPorCorreo.invalidate(normalizar(email));
    }
}
