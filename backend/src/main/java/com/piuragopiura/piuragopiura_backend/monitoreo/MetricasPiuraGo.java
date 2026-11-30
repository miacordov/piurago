package com.piuragopiura.piuragopiura_backend.monitoreo;

import com.piuragopiura.piuragopiura_backend.service.PosicionesService;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.Gauge;
import io.micrometer.core.instrument.MeterRegistry;
import org.springframework.stereotype.Component;

/**
 * Métricas de negocio de PiuraGo (Micrometer), además de las que Spring Boot
 * ya mide (tiempos y errores HTTP, JVM, pool de conexiones). Se leen en
 * /actuator/metrics y /actuator/prometheus con el token de monitoreo.
 *
 * <ul>
 *   <li>piurago.reportes.gps: reportes GPS recibidos (actividad colaborativa).</li>
 *   <li>piurago.eta.consultas{origen=REAL|SIMULADO}: qué parte del ETA sale de
 *       datos reales (cobertura del servicio).</li>
 *   <li>piurago.colaboradores.activos: colaboradores compartiendo ahora en
 *       toda la ciudad.</li>
 *   <li>piurago.auth.login{resultado=exitoso|fallido}: picos de fallidos
 *       pueden indicar un ataque de fuerza bruta.</li>
 * </ul>
 */
@Component
public class MetricasPiuraGo {

    private final MeterRegistry registry;
    private final Counter reportesGps;

    public MetricasPiuraGo(MeterRegistry registry, PosicionesService posicionesService) {
        this.registry = registry;
        this.reportesGps = Counter.builder("piurago.reportes.gps")
                .description("Reportes GPS recibidos de los colaboradores")
                .register(registry);
        Gauge.builder("piurago.colaboradores.activos", posicionesService,
                        PosicionesService::contarColaboradoresActivos)
                .description("Colaboradores compartiendo su GPS en la ventana reciente")
                .register(registry);
    }

    public void reporteGpsRecibido() {
        reportesGps.increment();
    }

    public void etaConsultada(String origen) {
        registry.counter("piurago.eta.consultas", "origen", origen == null ? "DESCONOCIDO" : origen)
                .increment();
    }

    public void login(boolean exitoso) {
        registry.counter("piurago.auth.login", "resultado", exitoso ? "exitoso" : "fallido").increment();
    }
}
