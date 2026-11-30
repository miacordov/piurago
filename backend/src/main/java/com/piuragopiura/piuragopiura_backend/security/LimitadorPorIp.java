package com.piuragopiura.piuragopiura_backend.security;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Component;

import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.LongSupplier;

/**
 * Límite de peticiones por IP con ventana fija (por defecto 10 por minuto). Se usa
 * para proteger el alta anónima y la autenticación de abuso. El reloj es inyectable
 * para poder probarlo sin depender del tiempo real.
 */
@Component
public class LimitadorPorIp {

    public record Resultado(boolean permitido, long retryAfterSegundos) {}

    private static final class Ventana {
        long inicioMs;
        int conteo;
    }

    private final int maxPorVentana;
    private final long ventanaMs;
    private final LongSupplier reloj;
    private final Map<String, Ventana> porIp = new ConcurrentHashMap<>();

    @Autowired
    public LimitadorPorIp(@Value("${piurago.seguridad.limite-ip-por-minuto:10}") int maxPorVentana) {
        this(maxPorVentana, 60_000L, System::currentTimeMillis);
    }

    LimitadorPorIp(int maxPorVentana, long ventanaMs, LongSupplier reloj) {
        this.maxPorVentana = maxPorVentana;
        this.ventanaMs = ventanaMs;
        this.reloj = reloj;
    }

    public Resultado evaluar(String ip) {
        long ahora = reloj.getAsLong();
        Ventana ventana = porIp.computeIfAbsent(ip, k -> new Ventana());
        synchronized (ventana) {
            if (ahora - ventana.inicioMs >= ventanaMs) {
                ventana.inicioMs = ahora;
                ventana.conteo = 0;
            }
            ventana.conteo++;
            if (ventana.conteo > maxPorVentana) {
                long restanteMs = ventana.inicioMs + ventanaMs - ahora;
                long retry = Math.max(1, (long) Math.ceil(restanteMs / 1000.0));
                return new Resultado(false, retry);
            }
            return new Resultado(true, 0);
        }
    }
}
