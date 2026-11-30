package com.piuragopiura.piuragopiura_backend.dto;

import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;
import jakarta.validation.constraints.NotNull;

import java.math.BigDecimal;

/** Lugar a guardar. El nombre lo valida el servicio (recortado, 1 a 40 caracteres). */
public record LugarGuardadoRequestDTO(
        String nombre,
        @NotNull(message = "Indica el tipo de lugar") TipoLugarGuardado tipo,
        @NotNull(message = "Indica la latitud") BigDecimal latitud,
        @NotNull(message = "Indica la longitud") BigDecimal longitud) {
}
