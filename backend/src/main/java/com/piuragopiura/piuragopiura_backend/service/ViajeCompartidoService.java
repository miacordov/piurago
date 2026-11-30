package com.piuragopiura.piuragopiura_backend.service;

import com.piuragopiura.piuragopiura_backend.dto.CrearViajeCompartidoDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionCompartidaDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoCreadoDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoPublicoDTO;

/** "Comparto mi viaje": enlace temporal con la última posición del registrado. */
public interface ViajeCompartidoService {

    /** Empieza a compartir (termina el que tuviera abierto). Solo registrados. */
    ViajeCompartidoCreadoDTO crear(Long idUsuario, CrearViajeCompartidoDTO request);

    /** Actualiza la última posición; 404 si no es suyo, terminó o venció. */
    void actualizarPosicion(Long idUsuario, String token, PosicionCompartidaDTO posicion);

    /** Deja de compartir y borra la posición. */
    void terminar(Long idUsuario, String token);

    /** Cierra los enlaces vencidos que nadie terminó y borra su posición; devuelve cuántos. */
    int cerrarVencidos();

    /** Lo que ve el contacto; 404 si el token no existe. */
    ViajeCompartidoPublicoDTO verPublico(String token);
}
