package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.dto.AporteDTO;
import com.piuragopiura.piuragopiura_backend.dto.MiMesDTO;
import com.piuragopiura.piuragopiura_backend.dto.MiTrayectoDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeResponseDTO;
import com.piuragopiura.piuragopiura_backend.security.UsuarioAutenticado;
import com.piuragopiura.piuragopiura_backend.service.MiTrayectoService;
import com.piuragopiura.piuragopiura_backend.service.ViajeService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

/** Historial de viajes del usuario registrado (el anónimo recibe 403). */
@RestController
@RequestMapping("/api/viajes")
public class ViajeController {

    private final ViajeService viajeService;
    private final MiTrayectoService miTrayectoService;

    public ViajeController(ViajeService viajeService, MiTrayectoService miTrayectoService) {
        this.miTrayectoService = miTrayectoService;
        this.viajeService = viajeService;
    }

    /** La app lo llama al bajarse del bus. */
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ViajeResponseDTO registrar(@AuthenticationPrincipal UsuarioAutenticado usuario,
                                      @Valid @RequestBody ViajeRequestDTO request) {
        return ViajeResponseDTO.desde(viajeService.registrar(usuario.getIdUsuario(), request));
    }

    /** "Mi aporte": puntos e insignias personales (sin ranking). */
    @GetMapping("/aporte")
    public AporteDTO aporte(@AuthenticationPrincipal UsuarioAutenticado usuario) {
        return viajeService.aporte(usuario.getIdUsuario());
    }

    /** "Mi trayecto": el viaje habitual a esta hora; 204 si todavía no lo aprendió. */
    @GetMapping("/mi-trayecto")
    public ResponseEntity<MiTrayectoDTO> miTrayecto(@AuthenticationPrincipal UsuarioAutenticado usuario) {
        return miTrayectoService.deAhora(usuario.getIdUsuario())
                .map(ResponseEntity::ok)
                .orElseGet(() -> ResponseEntity.noContent().build());
    }

    /** "Tu mes en PiuraGo": {@code ?mes=2026-11}; sin parámetro, el mes actual. */
    @GetMapping("/mi-mes")
    public MiMesDTO miMes(@AuthenticationPrincipal UsuarioAutenticado usuario,
                          @RequestParam(required = false) String mes) {
        return viajeService.miMes(usuario.getIdUsuario(), mes);
    }

    /** "Borrar mi historial". */
    @DeleteMapping
    public Map<String, Integer> borrarHistorial(@AuthenticationPrincipal UsuarioAutenticado usuario) {
        return Map.of("borrados", viajeService.borrarHistorial(usuario.getIdUsuario()));
    }
}
