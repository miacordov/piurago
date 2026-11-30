package com.piuragopiura.piuragopiura_backend.repository;

import com.piuragopiura.piuragopiura_backend.model.ReporteGps;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;

@Repository
public interface ReporteGpsRepository extends JpaRepository<ReporteGps, Long> {

    /**
     * Viajes compartidos desde {@code desde}: un viaje es un pasajero en una línea en un día
     * (no hay una entidad de viaje; es una estimación para el resumen de congestión).
     */
    @Query(value = """
            SELECT COUNT(*) FROM (
                SELECT DISTINCT id_usuario, id_ruta, CAST(fecha_hora AS DATE)
                FROM reporte_gps WHERE fecha_hora >= :desde
            ) viajes
            """, nativeQuery = true)
    long contarViajesDesde(@Param("desde") LocalDateTime desde);

    /**
     * Borra de una vez (un solo DELETE, sin cargar las entidades) los reportes con
     * fecha anterior a {@code limite} y devuelve cuántos borró. Usa idx_reporte_gps_fecha.
     */
    @Modifying
    @Query("DELETE FROM ReporteGps r WHERE r.fechaHora < :limite")
    int borrarAnterioresA(@Param("limite") LocalDateTime limite);

    List<ReporteGps> findByRuta_IdRutaOrderByFechaHoraDesc(Long idRuta, Pageable pageable);

    List<ReporteGps> findByRuta_IdRutaAndFechaHoraAfterOrderByFechaHoraDesc(
            Long idRuta, LocalDateTime desde, Pageable pageable);

    List<ReporteGps> findByUsuario_IdUsuarioOrderByFechaHoraDesc(Long idUsuario);

    /** Reportes que un usuario compartió en una línea entre dos momentos (para el resumen de su viaje). */
    long countByUsuario_IdUsuarioAndRuta_IdRutaAndFechaHoraBetween(Long idUsuario, Long idRuta,
                                                                   LocalDateTime desde, LocalDateTime hasta);

    /** Último reporte del usuario (para el límite de frecuencia y el salto de velocidad). */
    java.util.Optional<ReporteGps> findFirstByUsuario_IdUsuarioOrderByFechaHoraDesc(Long idUsuario);

    /**
     * Último reporte de cada colaborador de la ruta posterior a {@code desde}. Si un
     * colaborador tiene dos reportes con la misma hora, vienen los dos.
     */
    @Query("""
            SELECT r FROM ReporteGps r
            WHERE r.ruta.idRuta = :idRuta
              AND r.fechaHora > :desde
              AND r.fechaHora = (
                  SELECT MAX(r2.fechaHora) FROM ReporteGps r2
                  WHERE r2.ruta.idRuta = :idRuta
                    AND r2.usuario.idUsuario = r.usuario.idUsuario
                    AND r2.fechaHora > :desde)
            ORDER BY r.fechaHora DESC
            """)
    List<ReporteGps> findUltimaPorColaborador(@Param("idRuta") Long idRuta,
                                              @Param("desde") LocalDateTime desde);

    /** Colaboradores distintos con algún reporte posterior a {@code desde} (métrica de cobertura). */
    @Query("SELECT COUNT(DISTINCT r.usuario.idUsuario) FROM ReporteGps r WHERE r.fechaHora > :desde")
    long contarColaboradoresDesde(@Param("desde") LocalDateTime desde);
}
