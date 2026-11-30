package com.piuragopiura.piuragopiura_backend.dto;

import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;

import java.math.BigDecimal;

public record LugarGuardadoResponseDTO(
        Long idLugarGuardado,
        String nombre,
        TipoLugarGuardado tipo,
        BigDecimal latitud,
        BigDecimal longitud) {

    public static LugarGuardadoResponseDTO desde(LugarGuardado l) {
        return new LugarGuardadoResponseDTO(l.getIdLugarGuardado(), l.getNombre(), l.getTipo(),
                l.getLatitud(), l.getLongitud());
    }
}
