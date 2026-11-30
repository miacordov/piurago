package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.LugarGuardadoRequestDTO;
import com.piuragopiura.piuragopiura_backend.dto.LugarGuardadoResponseDTO;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.LugarGuardadoService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** "Mis lugares" del usuario registrado (el anónimo recibe 403: los guarda en su dispositivo). */
@RestController
@RequestMapping("/api/lugares-guardados")
public class LugarGuardadoController {

    private final LugarGuardadoService lugarGuardadoService;

    public LugarGuardadoController(LugarGuardadoService lugarGuardadoService) {
        this.lugarGuardadoService = lugarGuardadoService;
    }

    @GetMapping
    public List<LugarGuardadoResponseDTO> listar(@AuthenticationPrincipal UsuarioAutenticado usuario) {
        return lugarGuardadoService.listar(usuario.getIdUsuario()).stream()
                .map(LugarGuardadoResponseDTO::desde)
                .toList();
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public LugarGuardadoResponseDTO guardar(@AuthenticationPrincipal UsuarioAutenticado usuario,
                                            @Valid @RequestBody LugarGuardadoRequestDTO request) {
        return LugarGuardadoResponseDTO.desde(lugarGuardadoService.guardar(usuario.getIdUsuario(),
                request.nombre(), request.tipo(), request.latitud(), request.longitud()));
    }

    @DeleteMapping("/{idLugarGuardado}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void borrar(@AuthenticationPrincipal UsuarioAutenticado usuario, @PathVariable Long idLugarGuardado) {
        lugarGuardadoService.borrar(usuario.getIdUsuario(), idLugarGuardado);
    }
}
