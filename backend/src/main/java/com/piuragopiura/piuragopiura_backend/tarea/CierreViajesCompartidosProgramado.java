package com.piuragopiura.piuragopiura_backend.tarea;

import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Cada 10 minutos cierra los viajes compartidos que vencieron sin que nadie los
 * terminara y borra su última posición: la ubicación no queda guardada. El
 * intervalo se cambia con piurago.viaje-compartido.cierre-ms.
 */
@Component
@EnableScheduling
public class CierreViajesCompartidosProgramado {

    private static final Logger log = LoggerFactory.getLogger(CierreViajesCompartidosProgramado.class);

    private final ViajeCompartidoService service;

    public CierreViajesCompartidosProgramado(ViajeCompartidoService service) {
        this.service = service;
    }

    @Scheduled(fixedDelayString = "${piurago.viaje-compartido.cierre-ms:600000}",
            initialDelayString = "${piurago.viaje-compartido.cierre-ms:600000}")
    public void cerrarVencidos() {
        try {
            int cerrados = service.cerrarVencidos();
            if (cerrados > 0) log.info("Viajes compartidos vencidos cerrados: {}", cerrados);
        } catch (RuntimeException e) {
            // Un fallo (por ejemplo, la base caída) no debe detener las siguientes ejecuciones.
            log.warn("No se pudieron cerrar los viajes compartidos vencidos: {}", e.getMessage());
        }
    }
}
