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
     * Borra los usuarios anónimos sin actividad desde {@code limite} y devuelve
     * cuántos borró. Las claves foráneas hacia usuario son ON DELETE CASCADE, así
     * que se conservan los que todavía tienen reportes GPS (los antiguos ya los
     * purga RetencionGpsService) o reportes de la comunidad: borrarlos se llevaría
     * esos datos.
     */
    @Modifying
    @Query("""
            DELETE FROM UsuarioAnonimo u
            WHERE u.fechaUltimoAcceso < :limite
              AND NOT EXISTS (SELECT 1 FROM ReporteGps r WHERE r.usuario = u)
              AND NOT EXISTS (SELECT 1 FROM ReporteComunidad c WHERE c.usuario = u)
            """)
    int borrarAnonimosInactivos(@Param("limite") LocalDateTime limite);
}
