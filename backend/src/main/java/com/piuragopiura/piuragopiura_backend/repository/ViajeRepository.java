package com.piuragopiura.piuragopiura_backend.repository;

import com.piuragopiura.piuragopiura_backend.model.Viaje;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface ViajeRepository extends JpaRepository<Viaje, Long> {

    List<Viaje> findByUsuarioIdUsuarioOrderByInicioAsc(Long idUsuario);

    List<Viaje> findByUsuarioIdUsuarioAndInicioGreaterThanEqualOrderByInicioAsc(Long idUsuario, LocalDateTime desde);

    long countByUsuarioIdUsuarioAndInicioGreaterThanEqual(Long idUsuario, LocalDateTime desde);

    /** "Borrar mi historial": borra todos los viajes del usuario y devuelve cuántos. */
    @Modifying
    @Query("DELETE FROM Viaje v WHERE v.usuario.idUsuario = :idUsuario")
    int borrarDelUsuario(@Param("idUsuario") Long idUsuario);
}
