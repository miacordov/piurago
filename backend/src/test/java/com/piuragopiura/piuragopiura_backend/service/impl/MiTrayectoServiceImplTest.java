package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.MiTrayectoDTO;
import com.piuragopiura.piuragopiura_backend.model.HistoricoCongestion;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import com.piuragopiura.piuragopiura_backend.repository.HistoricoCongestionRepository;
import com.piuragopiura.piuragopiura_backend.repository.ViajeRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class MiTrayectoServiceImplTest {

    private static final ZoneId LIMA = ZoneId.of("America/Lima");
    /** Martes 1 de diciembre de 2026, 6:50. */
    private static final LocalDateTime AHORA = LocalDateTime.of(2026, 12, 1, 6, 50);

    @Mock private ViajeRepository viajeRepository;
    @Mock private HistoricoCongestionRepository historicoRepository;

    private MiTrayectoServiceImpl service;
    private Ruta rd10;
    private Ruta i18;
    private final List<Viaje> viajes = new ArrayList<>();

    @BeforeEach
    void setUp() {
        service = new MiTrayectoServiceImpl(viajeRepository, historicoRepository,
                Clock.fixed(AHORA.atZone(LIMA).toInstant(), LIMA));
        rd10 = ruta(10L, "RD-10");
        i18 = ruta(18L, "I-18");
        when(viajeRepository.findByUsuarioIdUsuarioAndInicioGreaterThanEqualOrderByInicioAsc(eq(7L), any()))
                .thenReturn(viajes);
        when(historicoRepository.findByRuta_IdRutaAndFranjaHorariaAndDiaSemanaAndParaderoIsNull(any(), any(), any()))
                .thenReturn(Optional.empty());
    }

    private static Ruta ruta(long id, String codigo) {
        Ruta r = new Ruta();
        r.setIdRuta(id);
        r.setCodigo(codigo);
        return r;
    }

    /** Un viaje Casa → UTP en la línea dada. */
    private Viaje casaUtp(Ruta ruta, LocalDateTime inicio, int minutos) {
        Viaje v = new Viaje();
        v.setRuta(ruta);
        v.setPartidaNombre("Casa");
        v.setPartidaLatitud(new BigDecimal("-5.194"));
        v.setPartidaLongitud(new BigDecimal("-80.633"));
        v.setLlegadaNombre("UTP");
        v.setLlegadaLatitud(new BigDecimal("-5.179"));
        v.setLlegadaLongitud(new BigDecimal("-80.654"));
        v.setInicio(inicio);
        v.setFin(inicio.plusMinutes(minutos));
        viajes.add(v);
        return v;
    }

    private void congestion(Ruta ruta, String nivel, String velocidad, String demora) {
        HistoricoCongestion h = new HistoricoCongestion();
        h.setRuta(ruta);
        h.setNivelCongestion(nivel);
        h.setVelocidadPromedio(new BigDecimal(velocidad));
        h.setDemoraPromedio(new BigDecimal(demora));
        when(historicoRepository.findByRuta_IdRutaAndFranjaHorariaAndDiaSemanaAndParaderoIsNull(
                ruta.getIdRuta(), "MANANA_PICO", "MAR")).thenReturn(Optional.of(h));
    }

    /** Lunes 23 a viernes 27 de noviembre (días hábiles) a la hora dada. */
    private static LocalDateTime habil(int dia, int hora, int minuto) {
        return LocalDateTime.of(2026, 11, dia, hora, minuto);
    }

    @Test
    void conMenosDeTresViajesTodaviaNoLoAprende() {
        casaUtp(rd10, habil(23, 7, 10), 25);
        casaUtp(rd10, habil(24, 7, 15), 25);

        assertThat(service.deAhora(7L)).isEmpty();
    }

    @Test
    void aprendeElTrayectoMasRepetidoAEstaHora() {
        casaUtp(rd10, habil(23, 7, 10), 25);
        casaUtp(rd10, habil(24, 7, 20), 27);
        casaUtp(rd10, habil(25, 7, 15), 26);

        MiTrayectoDTO t = service.deAhora(7L).orElseThrow();

        assertThat(t.partidaNombre()).isEqualTo("Casa");
        assertThat(t.llegadaNombre()).isEqualTo("UTP");
        assertThat(t.llegadaLatitud()).isEqualByComparingTo("-5.179");
        assertThat(t.viajes()).isEqualTo(3);
        assertThat(t.horaHabitual()).isEqualTo(LocalTime.of(7, 15));
        // Sin histórico de congestión: la de siempre y a la hora de siempre.
        assertThat(t.salidaSugerida()).isEqualTo(LocalTime.of(7, 15));
        assertThat(t.idRutaRecomendada()).isEqualTo(10L);
        assertThat(t.consejo()).isEqualTo("Sueles salir a las 7:15 y tomar la RD-10.");
        assertThat(t.lineas()).singleElement().satisfies(l -> {
            assertThat(l.codigo()).isEqualTo("RD-10");
            assertThat(l.minutosHabituales()).isEqualTo(26);
        });
    }

    @Test
    void ignoraViajesDeOtraHoraOFinDeSemanaOSinPartidaYLlegada() {
        casaUtp(rd10, habil(23, 7, 10), 25);
        casaUtp(rd10, habil(24, 7, 20), 25);
        casaUtp(rd10, habil(25, 13, 0), 25);                       // otra hora
        casaUtp(rd10, LocalDateTime.of(2026, 11, 28, 7, 0), 25);  // sábado
        casaUtp(rd10, habil(26, 7, 0), 25).setLlegadaLatitud(null); // sin llegada

        assertThat(service.deAhora(7L)).isEmpty();
    }

    @Test
    void siSuLineaVaLentaRecomiendaLaMasRapidaYAdelantaLaSalida() {
        casaUtp(rd10, habil(23, 7, 15), 30);
        casaUtp(rd10, habil(24, 7, 15), 32);
        casaUtp(rd10, habil(25, 7, 15), 31);
        casaUtp(i18, habil(26, 7, 15), 25);
        congestion(rd10, "ALTA", "7.5", "9");
        congestion(i18, "MEDIA", "14.0", "5.4");

        MiTrayectoDTO t = service.deAhora(7L).orElseThrow();

        assertThat(t.idRutaRecomendada()).isEqualTo(18L);
        assertThat(t.salidaSugerida()).isEqualTo(LocalTime.of(7, 10));
        assertThat(t.consejo())
                .isEqualTo("A esta hora la RD-10 suele ir lenta. Sal a las 7:10 y toma la I-18: llegas 6 min antes.");
        assertThat(t.lineas()).extracting(MiTrayectoDTO.Linea::codigo).containsExactly("RD-10", "I-18");
        assertThat(t.lineas().get(0).nivelCongestion()).isEqualTo("ALTA");
    }

    @Test
    void siSuLineaEsLaMejorSoloAdelantaLaSalidaPorLaDemora() {
        casaUtp(rd10, habil(23, 7, 0), 25);
        casaUtp(rd10, habil(24, 7, 0), 25);
        casaUtp(rd10, habil(25, 7, 0), 25);
        congestion(rd10, "MEDIA", "13.0", "4");

        MiTrayectoDTO t = service.deAhora(7L).orElseThrow();

        assertThat(t.salidaSugerida()).isEqualTo(LocalTime.of(6, 56));
        assertThat(t.consejo()).isEqualTo("A esta hora la RD-10 suele demorar 4 min más: sal a las 6:56.");
    }

    @Test
    void conDosTrayectosEligeElMasRepetido() {
        casaUtp(rd10, habil(23, 7, 0), 25);
        casaUtp(rd10, habil(24, 7, 0), 25);
        casaUtp(rd10, habil(25, 7, 0), 25);
        for (int d = 23; d <= 26; d++) {
            Viaje v = casaUtp(rd10, habil(d, 7, 30), 20);
            v.setLlegadaNombre("Mercado");
            v.setLlegadaLatitud(new BigDecimal("-5.200"));
        }

        assertThat(service.deAhora(7L).orElseThrow().llegadaNombre()).isEqualTo("Mercado");
    }

    @Test
    void siLaLineaNoTieneCodigoUsaSuNombre() {
        Ruta sinCodigo = ruta(1L, null);
        sinCodigo.setNombre("Grau - Castilla");
        casaUtp(sinCodigo, habil(23, 7, 0), 25);
        casaUtp(sinCodigo, habil(24, 7, 0), 25);
        casaUtp(sinCodigo, habil(25, 7, 0), 25);

        MiTrayectoDTO t = service.deAhora(7L).orElseThrow();

        assertThat(t.consejo()).isEqualTo("Sueles salir a las 7:00 y tomar la Grau - Castilla.");
        assertThat(t.lineas().get(0).codigo()).isEqualTo("Grau - Castilla");
    }
}
