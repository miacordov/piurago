package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.CrearViajeCompartidoDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionCompartidaDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoCreadoDTO;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

/** "Comparto mi viaje" del registrado: crear el enlace, mandar la posición y terminar. */
@RestController
@RequestMapping("/api/viajes-compartidos")
public class ViajeCompartidoController {

    private final ViajeCompartidoService service;

    public ViajeCompartidoController(ViajeCompartidoService service) {
        this.service = service;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ViajeCompartidoCreadoDTO crear(@AuthenticationPrincipal UsuarioAutenticado usuario,
                                          @Valid @RequestBody CrearViajeCompartidoDTO request) {
        return service.crear(usuario.getIdUsuario(), request);
    }

    @PutMapping("/{token}/posicion")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void posicion(@AuthenticationPrincipal UsuarioAutenticado usuario, @PathVariable String token,
                         @Valid @RequestBody PosicionCompartidaDTO posicion) {
        service.actualizarPosicion(usuario.getIdUsuario(), token, posicion);
    }

    @DeleteMapping("/{token}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void terminar(@AuthenticationPrincipal UsuarioAutenticado usuario, @PathVariable String token) {
        service.terminar(usuario.getIdUsuario(), token);
    }
}
