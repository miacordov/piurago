package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoPublicoDTO;
import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import jakarta.servlet.http.HttpServletRequest;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RestController;

/**
 * Lo que abre el contacto con el enlace (sin cuenta ni token): la página
 * {@code /v/{token}} y sus datos en {@code /api/publico/viajes-compartidos/{token}}.
 */
@RestController
public class ViajeCompartidoPublicoController {

    private final ViajeCompartidoService service;

    public ViajeCompartidoPublicoController(ViajeCompartidoService service) {
        this.service = service;
    }

    @GetMapping("/api/publico/viajes-compartidos/{token}")
    public ResponseEntity<ViajeCompartidoPublicoDTO> datos(@PathVariable String token, HttpServletRequest request) {
        return ResponseEntity.notFound().build();
    }

    @GetMapping("/v/{token}")
    public ResponseEntity<String> pagina(@PathVariable String token) {
        return ResponseEntity.notFound().build();
    }
}
