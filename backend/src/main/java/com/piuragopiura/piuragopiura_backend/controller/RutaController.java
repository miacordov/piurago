package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.EtaParaderoResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.ParaderoResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionesRutaResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.RutaResponseDTO;
import com.piuragopiura.piuragopiura_backend.service.EtaService;
import com.piuragopiura.piuragopiura_backend.service.PosicionesService;
import com.piuragopiura.piuragopiura_backend.service.RutaService;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/rutas")
public class RutaController {

    private final RutaService rutaService;
    private final PosicionesService posicionesService;
    private final EtaService etaService;

    public RutaController(RutaService rutaService, PosicionesService posicionesService,
                          EtaService etaService) {
        this.rutaService = rutaService;
        this.posicionesService = posicionesService;
        this.etaService = etaService;
    }

    @GetMapping
    public List<RutaResponseDTO> listarActivas() {
        return rutaService.listarActivas().stream()
                .map(RutaResponseDTO::desde)
                .toList();
    }

    @GetMapping("/{id}")
    public RutaResponseDTO obtenerPorId(@PathVariable Long id) {
        return RutaResponseDTO.desde(rutaService.obtenerPorId(id));
    }

    @GetMapping("/{id}/paraderos")
    public List<ParaderoResponseDTO> obtenerParaderos(@PathVariable Long id) {
        return rutaService.obtenerParaderos(id).stream()
                .map(ParaderoResponseDTO::desde)
                .toList();
    }

    /** Última posición de cada colaborador en la ventana reciente y cuántos hay (RF-06, RF-08). */
    @GetMapping("/{id}/posiciones")
    public PosicionesRutaResponseDTO obtenerPosiciones(@PathVariable Long id) {
        return posicionesService.obtenerPosiciones(id);
    }

    /** ETA hacia un paradero específico de la ruta (el que espera el pasajero). */
    @GetMapping("/{id}/eta")
    public EtaParaderoResponseDTO obtenerEtaHaciaParadero(@PathVariable Long id,
                                                          @RequestParam Long paradero) {
        return etaService.calcularEtaHaciaParadero(id, paradero);
    }
}