package com.piuragopiura.piuragopiura_backend.dto;

import com.piuragopiura.piuragopiura_backend.model.Viaje;

import java.time.LocalDateTime;

public record ViajeResponseDTO(Long idViaje, LocalDateTime inicio, LocalDateTime fin, boolean compartioGps) {

    public static ViajeResponseDTO desde(Viaje v) {
        return new ViajeResponseDTO(v.getIdViaje(), v.getInicio(), v.getFin(), v.getReportesGps() > 0);
    }
}
