package com.piuragopiura.piuragopiura_backend.repository;

import com.piuragopiura.piuragopiura_backend.model.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;

@Repository
public interface UsuarioRepository extends JpaRepository<Usuario, Long> {

    /**
     * Borra los usuarios anónimos sin actividad desde {@code limite} y que ya no
     * tienen reportes (los antiguos los purga RetencionGpsService). Devuelve cuántos
     * borró. La condición NOT EXISTS evita violar la clave foránea de reporte_gps.
     */
    @Modifying
    @Query("""
            DELETE FROM UsuarioAnonimo u
            WHERE u.fechaUltimoAcceso < :limite
              AND NOT EXISTS (SELECT 1 FROM ReporteGps r WHERE r.usuario = u)
            """)
    int borrarAnonimosInactivos(@Param("limite") LocalDateTime limite);
}
