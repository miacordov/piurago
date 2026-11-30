package com.piuragopiura.piuragopiura_backend.dto;

/**
 * "Tu mes en PiuraGo": resumen de los viajes del registrado en un mes, para
 * verlo y compartirlo. {@code mes} va como "2026-11".
 */
public record MiMesDTO(
        String mes,
        int viajes,
        int minutosABordo,
        int dias,
        int lineas,
        String lineaFavorita,
        String destinoFavorito,
        int viajesCompartidos,
        int puntos,
        int viajesMesAnterior) {
}
