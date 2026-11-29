package com.piuragopiura.piuragopiura_backend.tarea;

import com.piuragopiura.piuragopiura_backend.service.LimpiezaUsuariosService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

/**
 * Borra todos los días, a las 03:45 de Lima, los usuarios anónimos inactivos
 * (piurago.usuarios.inactividad-dias, 30 por defecto). Se apaga con
 * piurago.usuarios.limpieza-automatica=false y la hora se cambia con
 * piurago.usuarios.limpieza-cron.
 */
@Component
@EnableScheduling
@ConditionalOnProperty(name = "piurago.usuarios.limpieza-automatica", havingValue = "true", matchIfMissing = true)
public class LimpiezaUsuariosProgramada {

    private static final Logger log = LoggerFactory.getLogger(LimpiezaUsuariosProgramada.class);

    private final LimpiezaUsuariosService limpiezaUsuariosService;

    public LimpiezaUsuariosProgramada(LimpiezaUsuariosService limpiezaUsuariosService) {
        this.limpiezaUsuariosService = limpiezaUsuariosService;
    }

    @Scheduled(cron = "${piurago.usuarios.limpieza-cron:0 45 3 * * *}", zone = "America/Lima")
    public void borrarAnonimosInactivos() {
        try {
            int borrados = limpiezaUsuariosService.borrarAnonimosInactivos();
            log.info("Limpieza de usuarios: {} anónimos inactivos borrados", borrados);
        } catch (RuntimeException e) {
            log.warn("No se pudieron borrar los usuarios anónimos inactivos: {}", e.getMessage());
        }
    }
}
