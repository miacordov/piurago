package com.piuragopiura.piuragopiura_backend.dto;

import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

/**
 * Viaje en bus que la app registra al bajarse. El servidor fija el fin (ahora)
 * y el inicio (fin menos los minutos); la partida y la llegada son opcionales.
 */
public record ViajeRequestDTO(
        @NotNull(message = "Indica la línea") Long idRuta,
        Long idParaderoSubida,
        Long idParaderoBajada,
        String partidaNombre,
        BigDecimal partidaLatitud,
        BigDecimal partidaLongitud,
        String llegadaNombre,
        BigDecimal llegadaLatitud,
        BigDecimal llegadaLongitud,
        @NotNull(message = "Indica cuántos minutos duró") Integer minutos) {
}
