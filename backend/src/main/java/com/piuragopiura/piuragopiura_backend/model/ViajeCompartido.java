package com.piuragopiura.piuragopiura_backend.model;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.LocalDateTime;

/**
 * "Comparto mi viaje": enlace temporal (token) para que un contacto vea por
 * dónde va el pasajero. Solo guarda la última posición y la borra al terminar.
 */
@Entity
@Table(name = "viaje_compartido")
public class ViajeCompartido {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_viaje_compartido")
    private Long idViajeCompartido;

    @Column(name = "token", nullable = false, unique = true, length = 64)
    private String token;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_usuario", nullable = false)
    private Usuario usuario;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_ruta")
    private Ruta ruta;

    @Column(name = "destino_nombre", nullable = false, length = 80)
    private String destinoNombre;

    @Column(name = "creado_en", nullable = false)
    private LocalDateTime creadoEn;

    @Column(name = "vence_en", nullable = false)
    private LocalDateTime venceEn;

    @Column(name = "terminado_en")
    private LocalDateTime terminadoEn;

    @Column(name = "latitud", precision = 9, scale = 6)
    private BigDecimal latitud;

    @Column(name = "longitud", precision = 9, scale = 6)
    private BigDecimal longitud;

    @Column(name = "posicion_en")
    private LocalDateTime posicionEn;

    @Column(name = "etapa", length = 12)
    private String etapa;

    @Column(name = "paraderos_restantes")
    private Integer paraderosRestantes;

    public Long getIdViajeCompartido() { return idViajeCompartido; }
    public void setIdViajeCompartido(Long idViajeCompartido) { this.idViajeCompartido = idViajeCompartido; }
    public String getToken() { return token; }
    public void setToken(String token) { this.token = token; }
    public Usuario getUsuario() { return usuario; }
    public void setUsuario(Usuario usuario) { this.usuario = usuario; }
    public Ruta getRuta() { return ruta; }
    public void setRuta(Ruta ruta) { this.ruta = ruta; }
    public String getDestinoNombre() { return destinoNombre; }
    public void setDestinoNombre(String destinoNombre) { this.destinoNombre = destinoNombre; }
    public LocalDateTime getCreadoEn() { return creadoEn; }
    public void setCreadoEn(LocalDateTime creadoEn) { this.creadoEn = creadoEn; }
    public LocalDateTime getVenceEn() { return venceEn; }
    public void setVenceEn(LocalDateTime venceEn) { this.venceEn = venceEn; }
    public LocalDateTime getTerminadoEn() { return terminadoEn; }
    public void setTerminadoEn(LocalDateTime terminadoEn) { this.terminadoEn = terminadoEn; }
    public BigDecimal getLatitud() { return latitud; }
    public void setLatitud(BigDecimal latitud) { this.latitud = latitud; }
    public BigDecimal getLongitud() { return longitud; }
    public void setLongitud(BigDecimal longitud) { this.longitud = longitud; }
    public LocalDateTime getPosicionEn() { return posicionEn; }
    public void setPosicionEn(LocalDateTime posicionEn) { this.posicionEn = posicionEn; }
    public String getEtapa() { return etapa; }
    public void setEtapa(String etapa) { this.etapa = etapa; }
    public Integer getParaderosRestantes() { return paraderosRestantes; }
    public void setParaderosRestantes(Integer paraderosRestantes) { this.paraderosRestantes = paraderosRestantes; }
}
