package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.monitoreo.MetricasPiuraGo;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import com.piuragopiura.piuragopiura_backend.dto.EtaResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.ReporteGpsRequestDTO;
import com.piuragopiura.piuragopiura_backend.dto.ReporteGpsResponseDTO;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.EtaService;
import com.piuragopiura.piuragopiura_backend.service.ReporteGpsService;
import jakarta.validation.Valid;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/reportes-gps")
public class ReporteGpsController {

    private static final Logger log = LoggerFactory.getLogger(ReporteGpsController.class);

    private final ReporteGpsService reporteGpsService;
    private final EtaService etaService;
    private final MetricasPiuraGo metricas;

    public ReporteGpsController(ReporteGpsService reporteGpsService, EtaService etaService,
                                MetricasPiuraGo metricas) {
        this.reporteGpsService = reporteGpsService;
        this.etaService = etaService;
        this.metricas = metricas;
    }

    @PostMapping
    public ReporteGpsResponseDTO registrar(@AuthenticationPrincipal UsuarioAutenticado usuario,
                                           @Valid @RequestBody ReporteGpsRequestDTO request) {
        ReporteGpsResponseDTO respuesta = ReporteGpsResponseDTO.desde(reporteGpsService.registrarReporte(
                usuario.getIdUsuario(), request.idRuta(),
                request.latitud(), request.longitud()));
        metricas.reporteGpsRecibido();
        // Sin coordenadas en el log (RNF-08): solo qué ruta recibió el reporte.
        log.debug("Reporte GPS recibido ruta={}", request.idRuta());
        return respuesta;
    }

    @GetMapping("/eta/{idRuta}")
    public EtaResponseDTO obtenerEta(@PathVariable Long idRuta) {
        EtaResponseDTO eta = etaService.calcularEtaProximoParadero(idRuta);
        metricas.etaConsultada(eta.origen());
        return eta;
    }
}