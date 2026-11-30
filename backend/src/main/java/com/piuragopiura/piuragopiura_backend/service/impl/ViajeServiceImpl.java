package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeRepository;
import com.piuragopiura.piuragopiura_backend.service.ViajeService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.ZoneId;

@Service
public class ViajeServiceImpl implements ViajeService {

    static final int MAX_MINUTOS = 240;
    static final int MAX_VIAJES_POR_DIA = 30;
    static final int MAX_NOMBRE = 80;

    private final ViajeRepository viajeRepository;
    private final UsuarioRepository usuarioRepository;
    private final RutaRepository rutaRepository;
    private final ParaderoRepository paraderoRepository;
    private final ReporteGpsRepository reporteGpsRepository;
    private final Clock reloj;

    @Autowired
    public ViajeServiceImpl(ViajeRepository viajeRepository, UsuarioRepository usuarioRepository,
                            RutaRepository rutaRepository, ParaderoRepository paraderoRepository,
                            ReporteGpsRepository reporteGpsRepository) {
        this(viajeRepository, usuarioRepository, rutaRepository, paraderoRepository, reporteGpsRepository,
                Clock.system(ZoneId.of("America/Lima")));
    }

    /** Para los tests: el reloj fija el fin del viaje. */
    ViajeServiceImpl(ViajeRepository viajeRepository, UsuarioRepository usuarioRepository,
                     RutaRepository rutaRepository, ParaderoRepository paraderoRepository,
                     ReporteGpsRepository reporteGpsRepository, Clock reloj) {
        this.viajeRepository = viajeRepository;
        this.usuarioRepository = usuarioRepository;
        this.rutaRepository = rutaRepository;
        this.paraderoRepository = paraderoRepository;
        this.reporteGpsRepository = reporteGpsRepository;
        this.reloj = reloj;
    }

    @Override
    public Viaje registrar(Long idUsuario, ViajeRequestDTO viaje) {
        throw new UnsupportedOperationException("pendiente");
    }

    @Override
    public int borrarHistorial(Long idUsuario) {
        throw new UnsupportedOperationException("pendiente");
    }
}
