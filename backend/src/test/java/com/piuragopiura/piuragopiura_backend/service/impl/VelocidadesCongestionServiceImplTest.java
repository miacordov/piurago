package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.VelocidadesCongestionDTO;
import com.piuragopiura.piuragopiura_backend.model.HistoricoCongestion;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.repository.HistoricoCongestionRepository;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.time.ZoneOffset;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

/** GET /api/historico-congestion/velocidades: velocidad por línea y por tramo de una franja, en un solo pedido. */
@ExtendWith(MockitoExtension.class)
class VelocidadesCongestionServiceImplTest {

    // Lunes 30/11/2026 a las 7:30 en Lima = 12:30 UTC. El reloj está en UTC (como Render):
    // si el servicio no pasara a hora de Lima, la franja saldría MEDIO_DIA.
    private static final Clock RELOJ_UTC = Clock.fixed(
            LocalDateTime.of(2026, 11, 30, 7, 30).atZone(ZoneId.of("America/Lima")).toInstant(), ZoneOffset.UTC);

    @Mock private HistoricoCongestionRepository historicoRepository;
    @Mock private ReporteGpsRepository reporteGpsRepository;
    @Mock private RutaRepository rutaRepository;
    @Mock private ParaderoRepository paraderoRepository;

    private HistoricoCongestionServiceImpl service;

    @BeforeEach
    void setUp() {
        service = new HistoricoCongestionServiceImpl(historicoRepository, reporteGpsRepository, rutaRepository,
                paraderoRepository, RELOJ_UTC);
    }

    private Ruta ruta(long id, String codigo) {
        Ruta r = new Ruta();
        r.setIdRuta(id);
        r.setCodigo(codigo);
        r.setNombre("Línea " + codigo);
        return r;
    }

    private Paradero paradero(long id, String nombre) {
        Paradero p = new Paradero();
        p.setIdParadero(id);
        p.setNombre(nombre);
        p.setLatitud(BigDecimal.valueOf(-5.19));
        p.setLongitud(BigDecimal.valueOf(-80.63));
        p.setOrdenSecuencial((short) id);
        return p;
    }

    private HistoricoCongestion registro(Ruta ruta, Paradero desde, double velocidad, double demora, String nivel) {
        HistoricoCongestion h = new HistoricoCongestion();
        h.setRuta(ruta);
        h.setParadero(desde);
        h.setFranjaHoraria("MANANA_PICO");
        h.setDiaSemana("LUN");
        h.setVelocidadPromedio(BigDecimal.valueOf(velocidad));
        h.setDemoraPromedio(BigDecimal.valueOf(demora));
        h.setNivelCongestion(nivel);
        return h;
    }

    @Test
    void sinFranjaNiDiaUsaLosDeAhoraEnLima() {
        when(historicoRepository.findByFranjaHorariaAndDiaSemana("MANANA_PICO", "LUN")).thenReturn(List.of());

        VelocidadesCongestionDTO resultado = service.velocidades(null, " ");

        assertThat(resultado.franjaHoraria()).isEqualTo("MANANA_PICO");
        assertThat(resultado.diaSemana()).isEqualTo("LUN");
        assertThat(resultado.lineas()).isEmpty();
    }

    @Test
    void devuelveCadaLineaConSuVelocidadSusTramosYLasMuestras() {
        Ruta rd10 = ruta(1L, "RD-10");
        Paradero p1 = paradero(11L, "Grau");
        Paradero p2 = paradero(12L, "Sánchez Cerro");
        Paradero p3 = paradero(13L, "Óvalo Bolognesi");
        when(historicoRepository.findByFranjaHorariaAndDiaSemana("TARDE_PICO", "VIE")).thenReturn(List.of(
                registro(rd10, null, 14.5, 1.74, "MEDIA"),
                registro(rd10, p1, 8.0, 5.1, "ALTA"),
                registro(rd10, p2, 22.0, 0.33, "BAJA")));
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(1L)).thenReturn(List.of(p1, p2, p3));

        VelocidadesCongestionDTO resultado = service.velocidades("tarde_pico", "vie");

        assertThat(resultado.franjaHoraria()).isEqualTo("TARDE_PICO");
        assertThat(resultado.diaSemana()).isEqualTo("VIE");
        assertThat(resultado.lineas()).hasSize(1);
        VelocidadesCongestionDTO.Linea linea = resultado.lineas().get(0);
        assertThat(linea.idRuta()).isEqualTo(1L);
        assertThat(linea.codigoRuta()).isEqualTo("RD-10");
        assertThat(linea.velocidadKmh()).isEqualByComparingTo("14.5");
        assertThat(linea.nivel()).isEqualTo("MEDIA");
        assertThat(linea.demoraMinPorKm()).isEqualByComparingTo("1.74");
        // Un registro de la línea completa y dos de tramos.
        assertThat(linea.muestras()).isEqualTo(3);
        assertThat(linea.tramos()).hasSize(2);
        VelocidadesCongestionDTO.Tramo lento = linea.tramos().get(0);
        assertThat(lento.idParaderoDesde()).isEqualTo(11L);
        assertThat(lento.idParaderoHasta()).isEqualTo(12L);
        assertThat(lento.desde()).isEqualTo("Grau");
        assertThat(lento.hasta()).isEqualTo("Sánchez Cerro");
        assertThat(lento.velocidadKmh()).isEqualByComparingTo("8.0");
        assertThat(lento.nivel()).isEqualTo("ALTA");
        assertThat(linea.tramos().get(1).idParaderoHasta()).isEqualTo(13L);
    }

    @Test
    void unaLineaSinTramosNoConsultaSusParaderos() {
        when(historicoRepository.findByFranjaHorariaAndDiaSemana("NOCHE", "DOM")).thenReturn(List.of(
                registro(ruta(2L, "U-01"), null, 20.0, 0.6, "BAJA")));

        VelocidadesCongestionDTO resultado = service.velocidades("NOCHE", "DOM");

        assertThat(resultado.lineas()).singleElement().satisfies(l -> {
            assertThat(l.muestras()).isEqualTo(1);
            assertThat(l.tramos()).isEmpty();
        });
        verifyNoInteractions(paraderoRepository);
    }

    @Test
    void rechazaUnaFranjaInvalidaAntesDeConsultar() {
        assertThatThrownBy(() -> service.velocidades("TARDE", "LUN"))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("franjaHoraria inválido");
        verifyNoInteractions(historicoRepository);
    }
}
