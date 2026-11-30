package com.piuragopiura.piuragopiura_backend.dto;

import jakarta.validation.constraints.NotBlank;

/** Pedido para empezar a compartir un viaje: a dónde va y, si se sabe, en qué línea. */
public record CrearViajeCompartidoDTO(
        @NotBlank(message = "Indica a dónde vas") String destinoNombre,
        Long idRuta) {
}
