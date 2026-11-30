package com.piuragopiura.piuragopiura_backend.dto;

import java.util.List;

/**
 * "Mi aporte": puntos e insignias personales del registrado, calculados con su
 * historial de viajes. No hay ranking: cada uno ve solo lo suyo.
 */
public record AporteDTO(int puntos, int viajes, int viajesCompartidos, List<Insignia> insignias) {

    /** Una insignia con su avance: {@code progreso} de {@code meta}. */
    public record Insignia(String codigo, String nombre, String descripcion,
                           boolean obtenida, int progreso, int meta) {
    }
}
