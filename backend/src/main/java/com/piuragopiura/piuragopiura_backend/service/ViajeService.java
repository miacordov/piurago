package com.piuragopiura.piuragopiura_backend.service;

import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.model.Viaje;

/** Historial de viajes del usuario registrado (base de "Mi trayecto", insignias y "Tu mes"). */
public interface ViajeService {

    /**
     * Registra un viaje que terminó ahora y duró {@code minutos}. Cuenta los
     * reportes GPS que el usuario compartió en esa línea durante el viaje.
     */
    Viaje registrar(Long idUsuario, ViajeRequestDTO viaje);

    /** "Borrar mi historial": borra todos sus viajes y devuelve cuántos eran. */
    int borrarHistorial(Long idUsuario);
}
