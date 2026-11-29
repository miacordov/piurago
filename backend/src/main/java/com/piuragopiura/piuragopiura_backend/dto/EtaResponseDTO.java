package com.piuragopiura.piuragopiura_backend.dto;

/**
 * ETA al próximo paradero del bus de una línea.
 *
 * <p>{@code origen} es "REAL" cuando hay suficientes colaboradores reportando
 * (ver piurago.eta.colaboradores-minimos) y "SIMULADO" en caso contrario.
 * {@code numeroColaboradores} es cuántos pasajeros aportaron datos recientes y
 * {@code confianza} resume su respaldo: "BAJA" con uno, "ALTA" con dos o más.
 */
public record EtaResponseDTO(
        Long idRuta,
        Long idParadero,
        Double minutosEstimados,
        Double velocidadPromedioKmh,
        String origen,            // "REAL" o "SIMULADO"
        Integer numeroColaboradores,
        String confianza          // "BAJA" o "ALTA"
) {
}
