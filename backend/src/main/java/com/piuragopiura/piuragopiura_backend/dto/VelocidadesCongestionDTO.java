package com.piuragopiura.piuragopiura_backend.dto;

import java.math.BigDecimal;
import java.util.List;

/**
 * Velocidad histórica de todas las líneas (y de sus tramos entre paraderos) en una franja y un día,
 * para que el planificador estime el tiempo en bus con un solo pedido.
 */
public record VelocidadesCongestionDTO(
        String franjaHoraria,
        String diaSemana,
        List<Linea> lineas
) {
    /**
     * Una línea. {@code muestras} cuenta los registros del histórico que la describen en la franja
     * (la línea completa más cada tramo con datos): con pocas muestras la estimación es más débil.
     */
    public record Linea(
            Long idRuta,
            String codigoRuta,
            BigDecimal velocidadKmh,
            String nivel,
            BigDecimal demoraMinPorKm,
            int muestras,
            List<Tramo> tramos
    ) {}

    /** Tramo entre dos paraderos consecutivos; {@code idParaderoHasta} es null en el último paradero. */
    public record Tramo(
            Long idParaderoDesde,
            Long idParaderoHasta,
            String desde,
            String hasta,
            BigDecimal velocidadKmh,
            String nivel,
            BigDecimal demoraMinPorKm
    ) {}
}
