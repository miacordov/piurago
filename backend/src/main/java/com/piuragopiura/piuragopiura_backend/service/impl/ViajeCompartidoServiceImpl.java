package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.CrearViajeCompartidoDTO;
import com.piuragopiura.piuragopiura_backend.dto.PosicionCompartidaDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoCreadoDTO;
import com.piuragopiura.piuragopiura_backend.dto.ViajeCompartidoPublicoDTO;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeCompartidoRepository;
import com.piuragopiura.piuragopiura_backend.service.ViajeCompartidoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.security.SecureRandom;
import java.time.Clock;
import java.time.ZoneId;

@Service
public class ViajeCompartidoServiceImpl implements ViajeCompartidoService {

    private final ViajeCompartidoRepository repository;
    private final UsuarioRepository usuarioRepository;
    private final RutaRepository rutaRepository;
    private final Clock reloj;
    private final SecureRandom azar;

    @Autowired
    public ViajeCompartidoServiceImpl(ViajeCompartidoRepository repository, UsuarioRepository usuarioRepository,
                                      RutaRepository rutaRepository) {
        this(repository, usuarioRepository, rutaRepository, Clock.system(ZoneId.of("America/Lima")),
                new SecureRandom());
    }

    ViajeCompartidoServiceImpl(ViajeCompartidoRepository repository, UsuarioRepository usuarioRepository,
                               RutaRepository rutaRepository, Clock reloj, SecureRandom azar) {
        this.repository = repository;
        this.usuarioRepository = usuarioRepository;
        this.rutaRepository = rutaRepository;
        this.reloj = reloj;
        this.azar = azar;
    }

    @Override
    public ViajeCompartidoCreadoDTO crear(Long idUsuario, CrearViajeCompartidoDTO request) {
        throw new UnsupportedOperationException("pendiente");
    }

    @Override
    public void actualizarPosicion(Long idUsuario, String token, PosicionCompartidaDTO posicion) {
        throw new UnsupportedOperationException("pendiente");
    }

    @Override
    public void terminar(Long idUsuario, String token) {
        throw new UnsupportedOperationException("pendiente");
    }

    @Override
    public ViajeCompartidoPublicoDTO verPublico(String token) {
        throw new UnsupportedOperationException("pendiente");
    }
}
