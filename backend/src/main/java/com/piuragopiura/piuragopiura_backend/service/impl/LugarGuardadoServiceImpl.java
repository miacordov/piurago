package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;
import com.piuragopiura.piuragopiura_backend.repository.LugarGuardadoRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.service.LugarGuardadoService;
import org.springframework.stereotype.Service;

import java.math.BigDecimal;
import java.util.List;

@Service
public class LugarGuardadoServiceImpl implements LugarGuardadoService {

    static final int MAX_LUGARES = 20;
    static final int MAX_NOMBRE = 40;

    private final LugarGuardadoRepository lugarGuardadoRepository;
    private final UsuarioRepository usuarioRepository;

    public LugarGuardadoServiceImpl(LugarGuardadoRepository lugarGuardadoRepository,
                                    UsuarioRepository usuarioRepository) {
        this.lugarGuardadoRepository = lugarGuardadoRepository;
        this.usuarioRepository = usuarioRepository;
    }

    @Override
    public List<LugarGuardado> listar(Long idUsuario) {
        throw new UnsupportedOperationException("pendiente");
    }

    @Override
    public LugarGuardado guardar(Long idUsuario, String nombre, TipoLugarGuardado tipo,
                                 BigDecimal latitud, BigDecimal longitud) {
        throw new UnsupportedOperationException("pendiente");
    }

    @Override
    public void borrar(Long idUsuario, Long idLugarGuardado) {
        throw new UnsupportedOperationException("pendiente");
    }
}
