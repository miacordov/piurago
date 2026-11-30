package com.piuragopiura.piuragopiura_backend.dto;

import java.time.LocalDateTime;

/** El enlace se arma con el token: {@code <backend>/v/<token>}. */
public record ViajeCompartidoCreadoDTO(String token, String ruta, LocalDateTime venceEn) {
}
