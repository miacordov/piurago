package com.piuragopiura.piuragopiura_backend.dto;

import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

/**
 * Última posición del viaje compartido. {@code etapa}: CAMINANDO, ESPERANDO o
 * A_BORDO; {@code paraderosRestantes}: los que faltan para bajarse (a bordo).
 */
public record PosicionCompartidaDTO(
        @NotNull(message = "Falta la latitud") BigDecimal latitud,
        @NotNull(message = "Falta la longitud") BigDecimal longitud,
        String etapa,
        Integer paraderosRestantes) {
}
