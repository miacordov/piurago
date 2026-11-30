package com.piuragopiura.piuragopiura_backend.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * Resumen de un viaje en bus del usuario registrado: línea, paraderos, partida,
 * llegada y horario. No guarda el recorrido GPS; la partida y la llegada van
 * redondeadas a unos 100 m. Se borra con "Borrar mi historial".
 */
@Entity
@Table(name = "viaje")
public class Viaje {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_viaje")
    private Long idViaje;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_usuario", nullable = false)
    private Usuario usuario;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_ruta")
    private Ruta ruta;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_paradero_subida")
    private Paradero paraderoSubida;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_paradero_bajada")
    private Paradero paraderoBajada;

    @Column(name = "partida_nombre", length = 80)
    private String partidaNombre;

    @Column(name = "partida_latitud", precision = 9, scale = 6)
    private BigDecimal partidaLatitud;

    @Column(name = "partida_longitud", precision = 9, scale = 6)
    private BigDecimal partidaLongitud;

    @Column(name = "llegada_nombre", length = 80)
    private String llegadaNombre;

    @Column(name = "llegada_latitud", precision = 9, scale = 6)
    private BigDecimal llegadaLatitud;

    @Column(name = "llegada_longitud", precision = 9, scale = 6)
    private BigDecimal llegadaLongitud;

    @Column(name = "inicio", nullable = false)
    private LocalDateTime inicio;

    @Column(name = "fin", nullable = false)
    private LocalDateTime fin;

    /** Reportes GPS que el usuario compartió en esa línea durante el viaje. */
    @Column(name = "reportes_gps", nullable = false)
    private Integer reportesGps = 0;

    public Long getIdViaje() { return idViaje; }
    public void setIdViaje(Long idViaje) { this.idViaje = idViaje; }

    public Usuario getUsuario() { return usuario; }
    public void setUsuario(Usuario usuario) { this.usuario = usuario; }

    public Ruta getRuta() { return ruta; }
    public void setRuta(Ruta ruta) { this.ruta = ruta; }

    public Paradero getParaderoSubida() { return paraderoSubida; }
    public void setParaderoSubida(Paradero paraderoSubida) { this.paraderoSubida = paraderoSubida; }

    public Paradero getParaderoBajada() { return paraderoBajada; }
    public void setParaderoBajada(Paradero paraderoBajada) { this.paraderoBajada = paraderoBajada; }

    public String getPartidaNombre() { return partidaNombre; }
    public void setPartidaNombre(String partidaNombre) { this.partidaNombre = partidaNombre; }

    public BigDecimal getPartidaLatitud() { return partidaLatitud; }
    public void setPartidaLatitud(BigDecimal partidaLatitud) { this.partidaLatitud = partidaLatitud; }

    public BigDecimal getPartidaLongitud() { return partidaLongitud; }
    public void setPartidaLongitud(BigDecimal partidaLongitud) { this.partidaLongitud = partidaLongitud; }

    public String getLlegadaNombre() { return llegadaNombre; }
    public void setLlegadaNombre(String llegadaNombre) { this.llegadaNombre = llegadaNombre; }

    public BigDecimal getLlegadaLatitud() { return llegadaLatitud; }
    public void setLlegadaLatitud(BigDecimal llegadaLatitud) { this.llegadaLatitud = llegadaLatitud; }

    public BigDecimal getLlegadaLongitud() { return llegadaLongitud; }
    public void setLlegadaLongitud(BigDecimal llegadaLongitud) { this.llegadaLongitud = llegadaLongitud; }

    public LocalDateTime getInicio() { return inicio; }
    public void setInicio(LocalDateTime inicio) { this.inicio = inicio; }

    public LocalDateTime getFin() { return fin; }
    public void setFin(LocalDateTime fin) { this.fin = fin; }

    public Integer getReportesGps() { return reportesGps; }
    public void setReportesGps(Integer reportesGps) { this.reportesGps = reportesGps; }
}
