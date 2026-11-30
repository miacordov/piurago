package com.piuragopiura.piuragopiura_backend.exception;

/**
 * El usuario envió un reporte GPS antes de que pasara el intervalo mínimo
 * configurado. El manejador global la traduce a 429 con cabecera Retry-After.
 */
public class LimiteFrecuenciaException extends RuntimeException {

    private final int retryAfterSegundos;

    public LimiteFrecuenciaException(String mensaje, int retryAfterSegundos) {
        super(mensaje);
        this.retryAfterSegundos = retryAfterSegundos;
    }

    public int getRetryAfterSegundos() {
        return retryAfterSegundos;
    }
}
