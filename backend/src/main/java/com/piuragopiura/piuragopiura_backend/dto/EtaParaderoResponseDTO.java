package com.piuragopiura.piuragopiura_backend.dto;

/**
 * ETA hacia un paradero específico (el que espera el pasajero), no al próximo
 * paradero del bus. Se calcula con las posiciones recientes de todos los
 * colaboradores de la línea y la distancia a lo largo de la ruta.
 *
 * <p>Si no hay buses acercándose al paradero, {@code origen} es "SIMULADO" y se
 * informa la {@code frecuenciaMinutos} de la línea; con buses, "REAL" y se llenan
 * {@code numeroBuses}, {@code edadDatoSegundos} y {@code velocidadKmh}.
 */
public record EtaParaderoResponseDTO(
        Long idRuta,
        Long idParadero,
        Double minutosEstimados,
        String origen,            // "REAL" o "SIMULADO"
        Integer numeroBuses,
        Long edadDatoSegundos,
        Double velocidadKmh,
        Integer frecuenciaMinutos // solo en SIMULADO
) {
}
