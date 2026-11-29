package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.service.LimpiezaUsuariosService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Clock;
import java.time.LocalDateTime;

/**
 * Borra los usuarios anónimos sin actividad en los últimos N días (30 por defecto).
 * Sus reportes ya los purga RetencionGpsService; esta tarea limpia las cuentas que
 * quedaron sin uso.
 */
@Service
public class LimpiezaUsuariosServiceImpl implements LimpiezaUsuariosService {

    private final UsuarioRepository usuarioRepository;
    private final int inactividadDias;
    private final Clock reloj;

    @Autowired
    public LimpiezaUsuariosServiceImpl(UsuarioRepository usuarioRepository,
                                       @Value("${piurago.usuarios.inactividad-dias:30}") int inactividadDias) {
        this(usuarioRepository, inactividadDias, Clock.systemDefaultZone());
    }

    LimpiezaUsuariosServiceImpl(UsuarioRepository usuarioRepository, int inactividadDias, Clock reloj) {
        if (inactividadDias < 1) {
            throw new IllegalArgumentException(
                    "piurago.usuarios.inactividad-dias debe ser de al menos 1: " + inactividadDias);
        }
        this.usuarioRepository = usuarioRepository;
        this.inactividadDias = inactividadDias;
        this.reloj = reloj;
    }

    public int getInactividadDias() {
        return inactividadDias;
    }

    @Override
    @Transactional
    public int borrarAnonimosInactivos() {
        LocalDateTime limite = LocalDateTime.now(reloj).minusDays(inactividadDias);
        return usuarioRepository.borrarAnonimosInactivos(limite);
    }
}
