package com.piuragopiura.piuragopiura_backend.service;

import com.piuragopiura.piuragopiura_backend.dto.MiTrayectoDTO;

import java.util.Optional;

/** Aprende el viaje habitual del registrado y sugiere cuándo salir y qué línea tomar. */
public interface MiTrayectoService {

    /** El trayecto habitual a esta hora, o vacío si todavía no hay suficientes viajes. */
    Optional<MiTrayectoDTO> deAhora(Long idUsuario);
}
