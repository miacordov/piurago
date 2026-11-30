package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.TipoLugarGuardado;
import com.piuragopiura.piuragopiura_backend.model.Usuario;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.repository.LugarGuardadoRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.service.LugarGuardadoService;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.Comparator;
import java.util.List;

@Service
public class LugarGuardadoServiceImpl implements LugarGuardadoService {

    static final int MAX_LUGARES = 20;
    static final int MAX_NOMBRE = 40;

    /** Casa, Estudio y Trabajo arriba; el resto conserva el orden de creación (el sort es estable). */
    private static final Comparator<LugarGuardado> ORDEN = Comparator.comparingInt(l -> switch (l.getTipo()) {
        case CASA -> 0;
        case ESTUDIO -> 1;
        case TRABAJO -> 2;
        default -> 3;
    });

    private final LugarGuardadoRepository lugarGuardadoRepository;
    private final UsuarioRepository usuarioRepository;

    public LugarGuardadoServiceImpl(LugarGuardadoRepository lugarGuardadoRepository,
                                    UsuarioRepository usuarioRepository) {
        this.lugarGuardadoRepository = lugarGuardadoRepository;
        this.usuarioRepository = usuarioRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public List<LugarGuardado> listar(Long idUsuario) {
        return lugarGuardadoRepository.findByUsuarioIdUsuarioOrderByFechaCreacionAsc(idUsuario).stream()
                .sorted(ORDEN)
                .toList();
    }

    @Override
    @Transactional
    public LugarGuardado guardar(Long idUsuario, String nombre, TipoLugarGuardado tipo,
                                 BigDecimal latitud, BigDecimal longitud) {
        String texto = nombre == null ? "" : nombre.strip();
        if (texto.isEmpty()) {
            throw new IllegalArgumentException("Ponle un nombre al lugar");
        }
        if (texto.length() > MAX_NOMBRE) {
            throw new IllegalArgumentException("El nombre admite hasta " + MAX_NOMBRE + " caracteres");
        }
        if (tipo == null) {
            throw new IllegalArgumentException("Indica el tipo de lugar");
        }
        if (latitud == null || longitud == null) {
            throw new IllegalArgumentException("El lugar necesita latitud y longitud");
        }
        CoordenadasPeru.validar(latitud, longitud);

        Usuario usuario = usuarioRepository.findById(idUsuario)
                .orElseThrow(() -> new RecursoNoEncontradoException("Usuario no encontrado: " + idUsuario));
        if (!(usuario instanceof UsuarioRegistrado)) {
            throw new SoloRegistradosException("Crea tu cuenta gratis para guardar tus lugares en ella");
        }

        List<LugarGuardado> actuales = lugarGuardadoRepository.findByUsuarioIdUsuarioOrderByFechaCreacionAsc(idUsuario);
        LugarGuardado lugar = actuales.stream()
                .filter(l -> l.getNombre().equalsIgnoreCase(texto) || (tipo.esUnico() && l.getTipo() == tipo))
                .findFirst()
                .orElse(null);
        if (lugar == null) {
            if (actuales.size() >= MAX_LUGARES) {
                throw new IllegalArgumentException(
                        "Puedes guardar hasta " + MAX_LUGARES + " lugares. Borra uno para agregar otro.");
            }
            lugar = new LugarGuardado();
            lugar.setUsuario(usuario);
        }
        lugar.setNombre(texto);
        lugar.setTipo(tipo);
        lugar.setLatitud(latitud);
        lugar.setLongitud(longitud);
        return lugarGuardadoRepository.save(lugar);
    }

    @Override
    @Transactional
    public void borrar(Long idUsuario, Long idLugarGuardado) {
        LugarGuardado lugar = lugarGuardadoRepository
                .findByIdLugarGuardadoAndUsuarioIdUsuario(idLugarGuardado, idUsuario)
                .orElseThrow(() -> new RecursoNoEncontradoException("Lugar no encontrado: " + idLugarGuardado));
        lugarGuardadoRepository.delete(lugar);
    }
}
