package com.piuragopiura.piuragopiura_backend.dto;

import java.math.BigDecimal;
import java.time.LocalTime;
import java.util.List;

/**
 * "Mi trayecto": el viaje que el registrado suele hacer a esta hora (misma
 * partida y llegada), con la línea que conviene y a qué hora salir.
 */
public record MiTrayectoDTO(
        String partidaNombre, BigDecimal partidaLatitud, BigDecimal partidaLongitud,
        String llegadaNombre, BigDecimal llegadaLatitud, BigDecimal llegadaLongitud,
        int viajes,
        LocalTime horaHabitual,
        LocalTime salidaSugerida,
        Long idRutaRecomendada,
        String consejo,
        List<Linea> lineas) {

    /** Una línea que usó en ese trayecto, con su congestión típica a esa hora. */
    public record Linea(Long idRuta, String codigo, int viajes, int minutosHabituales,
                        String nivelCongestion, BigDecimal velocidadPromedio, BigDecimal demoraPromedio) {
    }
}
