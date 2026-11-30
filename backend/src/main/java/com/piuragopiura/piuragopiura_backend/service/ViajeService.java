package com.piuragopiura.piuragopiura_backend.service;

import com.piuragopiura.piuragopiura_backend.dto.AporteDTO;
import com.piuragopiura.piuragopiura_backend.dto.MiMesDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.model.Viaje;

/** Historial de viajes del usuario registrado (base de "Mi trayecto", insignias y "Tu mes"). */
public interface ViajeService {

    /**
     * Registra un viaje que terminó ahora y duró {@code minutos}. Cuenta los
     * reportes GPS que el usuario compartió en esa línea durante el viaje.
     */
    Viaje registrar(Long idUsuario, ViajeRequestDTO viaje);

    /** Puntos e insignias personales del usuario, con su historial de viajes. */
    AporteDTO aporte(Long idUsuario);

    /** "Tu mes en PiuraGo" del mes dado (null: el mes actual en Lima). */
    MiMesDTO miMes(Long idUsuario, String mes);

    /** "Borrar mi historial": borra todos sus viajes y devuelve cuántos eran. */
    int borrarHistorial(Long idUsuario);
}
