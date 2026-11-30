package com.piuragopiura.piuragopiura_backend.dto;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Congestión en una franja y un día, armada con el histórico de las rutas que tienen datos.
 *
 * @param rutasConDatos líneas con datos en la franja: con pocas, el nivel general es solo referencial
 * @param viajes        viajes compartidos (pasajero + línea + día) en los últimos 28 días
 * @param actualizadoEn hora de Lima del último recálculo del histórico; null si todavía no hubo uno
 *                      desde que arrancó el servidor
 */
public record ResumenCongestionDTO(
        String franjaHoraria,
        String diaSemana,
        String nivelGeneral,
        BigDecimal velocidadPromedio,
        BigDecimal demoraPromedio,
        int rutasConDatos,
        int puntosCriticos,
        List<Franja> porFranja,
        List<Tramo> tramosCriticos,
        long viajes,
        LocalDateTime actualizadoEn
) {
    /** Nivel de una franja del mismo día (para las barras por hora). */
    public record Franja(String franjaHoraria, String nivel, BigDecimal velocidadPromedio) {}

    /** Tramo entre dos paraderos consecutivos de una ruta (con sus ids, para buscar alternativas). */
    public record Tramo(
            Long idRuta,
            Long idParaderoDesde,
            Long idParaderoHasta,
            String codigoRuta,
            String nombreRuta,
            String desde,
            String hasta,
            BigDecimal velocidadPromedio,
            String nivel,
            long demoraMinutos
    ) {}
}
