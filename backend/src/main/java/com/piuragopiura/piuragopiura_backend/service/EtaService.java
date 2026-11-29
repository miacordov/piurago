package com.piuragopiura.piuragopiura_backend.service;

import com.piuragopiura.piuragopiura_backend.dto.EtaParaderoResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.EtaResponseDTO;

public interface EtaService {
    EtaResponseDTO calcularEtaProximoParadero(Long idRuta);

    /** ETA hacia un paradero específico de la ruta (el que espera el pasajero). */
    EtaParaderoResponseDTO calcularEtaHaciaParadero(Long idRuta, Long idParadero);
}