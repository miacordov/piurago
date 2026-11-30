package com.piuragopiura.piuragopiura_backend.controller;

import com.piuragopiura.piuragopiura_backend.service.LugarGuardadoService;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** "Mis lugares" del usuario registrado. */
@RestController
@RequestMapping("/api/lugares-guardados")
public class LugarGuardadoController {

    private final LugarGuardadoService lugarGuardadoService;

    public LugarGuardadoController(LugarGuardadoService lugarGuardadoService) {
        this.lugarGuardadoService = lugarGuardadoService;
    }
}
