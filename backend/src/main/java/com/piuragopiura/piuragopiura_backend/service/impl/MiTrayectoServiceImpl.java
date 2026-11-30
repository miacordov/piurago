package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.MiTrayectoDTO;
import com.piuragopiura.piuragopiura_backend.repository.HistoricoCongestionRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeRepository;
import com.piuragopiura.piuragopiura_backend.service.MiTrayectoService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.ZoneId;
import java.util.Optional;

@Service
public class MiTrayectoServiceImpl implements MiTrayectoService {

    private final ViajeRepository viajeRepository;
    private final HistoricoCongestionRepository historicoRepository;
    private final Clock reloj;

    @Autowired
    public MiTrayectoServiceImpl(ViajeRepository viajeRepository, HistoricoCongestionRepository historicoRepository) {
        this(viajeRepository, historicoRepository, Clock.system(ZoneId.of("America/Lima")));
    }

    MiTrayectoServiceImpl(ViajeRepository viajeRepository, HistoricoCongestionRepository historicoRepository,
                          Clock reloj) {
        this.viajeRepository = viajeRepository;
        this.historicoRepository = historicoRepository;
        this.reloj = reloj;
    }

    @Override
    public Optional<MiTrayectoDTO> deAhora(Long idUsuario) {
        return Optional.empty();
    }
}
