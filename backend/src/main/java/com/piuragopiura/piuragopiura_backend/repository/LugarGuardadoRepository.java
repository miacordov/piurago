package com.piuragopiura.piuragopiura_backend.repository;

import com.piuragopiura.piuragopiura_backend.model.LugarGuardado;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface LugarGuardadoRepository extends JpaRepository<LugarGuardado, Long> {

    List<LugarGuardado> findByUsuarioIdUsuarioOrderByFechaCreacionAsc(Long idUsuario);

    Optional<LugarGuardado> findByIdLugarGuardadoAndUsuarioIdUsuario(Long idLugarGuardado, Long idUsuario);
}
