package com.piuragopiura.piuragopiura_backend.service;

import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;

import java.math.BigDecimal;
import java.util.List;

/** "Mis lugares" del usuario registrado: se ven en cualquier dispositivo donde inicie sesión. */
public interface LugarGuardadoService {

    /** Casa, Estudio y Trabajo primero (en ese orden); después el resto, del más antiguo al más nuevo. */
    List<LugarGuardado> listar(Long idUsuario);

    /**
     * Guarda el lugar. Si ya hay uno con el mismo nombre (sin importar mayúsculas)
     * o, para Casa, Estudio y Trabajo, del mismo tipo, lo reemplaza.
     */
    LugarGuardado guardar(Long idUsuario, String nombre, TipoLugarGuardado tipo,
                          BigDecimal latitud, BigDecimal longitud);

    /** Borra un lugar propio; el de otro usuario responde como si no existiera. */
    void borrar(Long idUsuario, Long idLugarGuardado);
}
