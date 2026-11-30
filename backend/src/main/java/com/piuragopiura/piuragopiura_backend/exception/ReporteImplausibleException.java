package com.piuragopiura.piuragopiura_backend.exception;

/**
 * El reporte GPS no es creíble (salto de velocidad imposible respecto al reporte
 * anterior, o punto demasiado lejos del recorrido de la línea). El manejador
 * global la traduce a 422 Unprocessable Entity.
 */
public class ReporteImplausibleException extends RuntimeException {

    public ReporteImplausibleException(String mensaje) {
        super(mensaje);
    }
}
