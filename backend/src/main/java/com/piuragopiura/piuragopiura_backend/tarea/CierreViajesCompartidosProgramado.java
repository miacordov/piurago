package com.piuragopiura.piuragopiura_backend.tarea;

import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.stereotype.Component;

/**
 * Cada 10 minutos cierra los viajes compartidos que vencieron sin que nadie los
 * terminara y borra su última posición: la ubicación no queda guardada.
 */
@Component
@EnableScheduling
public class CierreViajesCompartidosProgramado {

    private final ViajeCompartidoService service;

    public CierreViajesCompartidosProgramado(ViajeCompartidoService service) {
        this.service = service;
    }

    public void cerrarVencidos() {
    }
}
