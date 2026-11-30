package com.piuragopiura.piuragopiura_backend.repository;

import com.piuragopiura.piuragopiura_backend.model.ViajeCompartido;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ViajeCompartidoRepository extends JpaRepository<ViajeCompartido, Long> {

    Optional<ViajeCompartido> findByToken(String token);

    List<ViajeCompartido> findByUsuarioIdUsuarioAndTerminadoEnIsNull(Long idUsuario);

    List<ViajeCompartido> findByTerminadoEnIsNullAndVenceEnBefore(java.time.LocalDateTime momento);
}
