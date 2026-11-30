package com.piuragopiura.piuragopiura_backend.service.impl;

import com.google.common.cache.Cache;
import com.google.common.cache.CacheBuilder;
import com.piuragopiura.piuragopiura_backend.dto.EtaParaderoResponseDTO;
import com.piuragopiura.piuragopiura_backend.dto.EtaResponseDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.ReporteGps;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.repository.HistoricoCongestionRepository;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.service.ReporteGpsService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.lenient;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EtaHaciaParaderoServiceImplTest {

    @Mock private ReporteGpsService reporteGpsService;
    @Mock private ParaderoRepository paraderoRepository;
    @Mock private RutaRepository rutaRepository;
    @Mock private HistoricoCongestionRepository historicoRepository;

    private EtaServiceImpl service;

    @BeforeEach
    void setUp() {
        Cache<Long, EtaResponseDTO> cache = CacheBuilder.newBuilder().build();
        Cache<String, EtaParaderoResponseDTO> cacheParadero = CacheBuilder.newBuilder().build();
        service = new EtaServiceImpl(reporteGpsService, paraderoRepository, rutaRepository,
                historicoRepository, cache, cacheParadero, 1);
    }

    private EtaServiceImpl serviceConMinimo(int colaboradoresMinimos) {
        return new EtaServiceImpl(reporteGpsService, paraderoRepository, rutaRepository,
                historicoRepository, CacheBuilder.newBuilder().build(),
                CacheBuilder.newBuilder().build(), colaboradoresMinimos);
    }

    // ---------- fixtures ----------

    private Ruta ruta(Integer frecuenciaMinutos) {
        Ruta ruta = new Ruta();
        ruta.setIdRuta(1L);
        ruta.setFrecuenciaMinutos(frecuenciaMinutos);
        return ruta;
    }

    /** Tres paraderos en línea, de norte (orden 1) a sur (orden 3). */
    private List<Paradero> paraderos() {
        return List.of(
                paradero(1L, (short) 1, -5.200),
                paradero(2L, (short) 2, -5.210),
                paradero(3L, (short) 3, -5.220));
    }

    private Paradero paradero(long id, short orden, double lat) {
        Paradero p = new Paradero();
        p.setIdParadero(id);
        p.setOrdenSecuencial(orden);
        p.setLatitud(BigDecimal.valueOf(lat));
        p.setLongitud(BigDecimal.valueOf(-80.630));
        return p;
    }

    private ReporteGps reporte(long idUsuario, double lat, LocalDateTime fechaHora) {
        UsuarioAnonimo u = new UsuarioAnonimo();
        u.setIdUsuario(idUsuario);
        ReporteGps r = new ReporteGps();
        r.setUsuario(u);
        r.setLatitud(BigDecimal.valueOf(lat));
        r.setLongitud(BigDecimal.valueOf(-80.630));
        r.setFechaHora(fechaHora);
        return r;
    }

    // ---------- casos ----------

    @Test
    void sinRuta_lanzaNoEncontrado() {
        when(rutaRepository.findById(9L)).thenReturn(Optional.empty());
        assertThatThrownBy(() -> service.calcularEtaHaciaParadero(9L, 3L))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    @Test
    void paraderoQueNoEsDeLaRuta_lanzaNoEncontrado() {
        when(rutaRepository.findById(1L)).thenReturn(Optional.of(ruta(10)));
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(1L))
                .thenReturn(paraderos());
        assertThatThrownBy(() -> service.calcularEtaHaciaParadero(1L, 99L))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    @Test
    void sinColaboradores_simuladoConFrecuencia() {
        when(rutaRepository.findById(1L)).thenReturn(Optional.of(ruta(10)));
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(1L))
                .thenReturn(paraderos());
        when(reporteGpsService.obtenerRecientes(eq(1L), any())).thenReturn(List.of());

        EtaParaderoResponseDTO eta = service.calcularEtaHaciaParadero(1L, 3L);

        assertThat(eta.origen()).isEqualTo("SIMULADO");
        assertThat(eta.idParadero()).isEqualTo(3L);
        assertThat(eta.numeroBuses()).isZero();
        assertThat(eta.frecuenciaMinutos()).isEqualTo(10);
        assertThat(eta.minutosEstimados()).isPositive();
        assertThat(eta.velocidadKmh()).isNull();
    }

    @Test
    void conColaboradoresAntesDelObjetivo_etaReal() {
        LocalDateTime ahora = LocalDateTime.now();
        when(rutaRepository.findById(1L)).thenReturn(Optional.of(ruta(10)));
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(1L))
                .thenReturn(paraderos());
        // Dos buses hacia el sur (lat decreciente). El bus 20 (cerca del paradero 2)
        // está más cerca del objetivo (paradero 3) que el bus 10 (cerca del 1).
        lenient().when(historicoRepository
                .findByRuta_IdRutaAndFranjaHorariaAndDiaSemanaAndParaderoIsNull(any(), any(), any()))
                .thenReturn(Optional.empty());
        when(reporteGpsService.obtenerRecientes(eq(1L), any())).thenReturn(List.of(
                reporte(10L, -5.201, ahora.minusSeconds(10)),
                reporte(10L, -5.199, ahora.minusSeconds(40)),
                reporte(20L, -5.211, ahora.minusSeconds(8)),
                reporte(20L, -5.209, ahora.minusSeconds(38))));

        EtaParaderoResponseDTO eta = service.calcularEtaHaciaParadero(1L, 3L);

        assertThat(eta.origen()).isEqualTo("REAL");
        assertThat(eta.idParadero()).isEqualTo(3L);
        assertThat(eta.numeroBuses()).isEqualTo(2);
        assertThat(eta.minutosEstimados()).isPositive();
        assertThat(eta.velocidadKmh()).isPositive();
        assertThat(eta.edadDatoSegundos()).isNotNull();
        assertThat(eta.frecuenciaMinutos()).isNull();
        assertThat(eta.numeroColaboradores()).isEqualTo(2);
        assertThat(eta.confianza()).isEqualTo("ALTA");
    }

    @Test
    void conUnSoloColaboradorYMinimoDeDosDevuelveSimulado() {
        LocalDateTime ahora = LocalDateTime.now();
        when(rutaRepository.findById(1L)).thenReturn(Optional.of(ruta(10)));
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(1L))
                .thenReturn(paraderos());
        lenient().when(historicoRepository
                .findByRuta_IdRutaAndFranjaHorariaAndDiaSemanaAndParaderoIsNull(any(), any(), any()))
                .thenReturn(Optional.empty());
        when(reporteGpsService.obtenerRecientes(eq(1L), any())).thenReturn(List.of(
                reporte(10L, -5.201, ahora.minusSeconds(10)),
                reporte(10L, -5.199, ahora.minusSeconds(40))));

        EtaParaderoResponseDTO eta = serviceConMinimo(2).calcularEtaHaciaParadero(1L, 3L);

        assertThat(eta.origen()).isEqualTo("SIMULADO");
        assertThat(eta.numeroBuses()).isZero();
        assertThat(eta.confianza()).isEqualTo("BAJA");
    }

    @Test
    void soloBusesPasadosElObjetivo_simulado() {
        LocalDateTime ahora = LocalDateTime.now();
        when(rutaRepository.findById(1L)).thenReturn(Optional.of(ruta(10)));
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(1L))
                .thenReturn(paraderos());
        // Objetivo = paradero 2 (orden 2); el único bus está pegado al paradero 3
        // (orden 3), ya pasó el objetivo.
        when(reporteGpsService.obtenerRecientes(eq(1L), any())).thenReturn(List.of(
                reporte(30L, -5.220, ahora.minusSeconds(10)),
                reporte(30L, -5.219, ahora.minusSeconds(40))));

        EtaParaderoResponseDTO eta = service.calcularEtaHaciaParadero(1L, 2L);

        assertThat(eta.origen()).isEqualTo("SIMULADO");
        assertThat(eta.numeroBuses()).isZero();
    }
}
