package com.piuragopiura.piuragopiura_backend.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Lo que ve el contacto en la página pública: sin nombre ni correo. Si el
 * viaje terminó o venció, sin posición. {@code estado}: EN_CAMINO, TERMINADO
 * o VENCIDO.
 */
public record ViajeCompartidoPublicoDTO(
        String estado,
        String destinoNombre,
        String linea,
        BigDecimal latitud,
        BigDecimal longitud,
        LocalDateTime actualizadoEn,
        String etapa,
        Integer paraderosRestantes) {
}
