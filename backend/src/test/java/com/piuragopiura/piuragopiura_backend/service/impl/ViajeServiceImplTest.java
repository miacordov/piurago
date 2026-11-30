package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.dto.ViajeRequestDTO;
import com.piuragopiura.piuragopiura_backend.exception.RecursoNoEncontradoException;
import com.piuragopiura.piuragopiura_backend.exception.SoloRegistradosException;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.model.UsuarioRegistrado;
import com.piuragopiura.piuragopiura_backend.model.Viaje;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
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
import java.time.ZoneId;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class ViajeServiceImplTest {

    private static final ZoneId LIMA = ZoneId.of("America/Lima");
    /** Martes 1 de diciembre de 2026, 7:40 en Lima. */
    private static final LocalDateTime AHORA = LocalDateTime.of(2026, 12, 1, 7, 40);

    @Mock private ViajeRepository viajeRepository;
    @Mock private UsuarioRepository usuarioRepository;
    @Mock private RutaRepository rutaRepository;
    @Mock private ParaderoRepository paraderoRepository;
    @Mock private ReporteGpsRepository reporteGpsRepository;

    private ViajeServiceImpl service;
    private UsuarioRegistrado carla;
    private Ruta rd10;
    private Paradero grau;
    private Paradero utp;

    @BeforeEach
    void setUp() {
        service = new ViajeServiceImpl(viajeRepository, usuarioRepository, rutaRepository, paraderoRepository,
                reporteGpsRepository, Clock.fixed(AHORA.atZone(LIMA).toInstant(), LIMA));
        carla = new UsuarioRegistrado();
        carla.setIdUsuario(7L);
        rd10 = new Ruta();
        rd10.setIdRuta(10L);
        grau = paradero(101L, rd10);
        utp = paradero(102L, rd10);
        when(usuarioRepository.findById(7L)).thenReturn(Optional.of(carla));
        when(rutaRepository.findById(10L)).thenReturn(Optional.of(rd10));
        when(paraderoRepository.findById(101L)).thenReturn(Optional.of(grau));
        when(paraderoRepository.findById(102L)).thenReturn(Optional.of(utp));
        when(viajeRepository.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    private static Paradero paradero(long id, Ruta ruta) {
        Paradero p = new Paradero();
        p.setIdParadero(id);
        p.setRuta(ruta);
        return p;
    }

    private static ViajeRequestDTO viaje(Long subida, Long bajada, String partida, String latPartida,
                                         String lonPartida, Integer minutos) {
        return new ViajeRequestDTO(10L, subida, bajada,
                partida, latPartida == null ? null : new BigDecimal(latPartida),
                lonPartida == null ? null : new BigDecimal(lonPartida),
                "UTP", new BigDecimal("-5.178912"), new BigDecimal("-80.654321"), minutos);
    }

    @Test
    void registraElViajeQueTerminaAhoraConSuPartidaYLlegada() {
        when(reporteGpsRepository.countByUsuario_IdUsuarioAndRuta_IdRutaAndFechaHoraBetween(
                7L, 10L, AHORA.minusMinutes(25), AHORA)).thenReturn(14L);

        Viaje v = service.registrar(7L, viaje(101L, 102L, "  Casa  ", "-5.194490", "-80.632820", 25));

        assertThat(v.getUsuario()).isSameAs(carla);
        assertThat(v.getRuta()).isSameAs(rd10);
        assertThat(v.getParaderoSubida()).isSameAs(grau);
        assertThat(v.getParaderoBajada()).isSameAs(utp);
        assertThat(v.getFin()).isEqualTo(AHORA);
        assertThat(v.getInicio()).isEqualTo(AHORA.minusMinutes(25));
        assertThat(v.getReportesGps()).isEqualTo(14);
        assertThat(v.getPartidaNombre()).isEqualTo("Casa");
        assertThat(v.getLlegadaNombre()).isEqualTo("UTP");
        verify(viajeRepository).save(v);
    }

    @Test
    void laPartidaYLaLlegadaSeGuardanRedondeadasACienMetros() {
        Viaje v = service.registrar(7L, viaje(null, null, "Casa", "-5.194490", "-80.632820", 25));

        assertThat(v.getPartidaLatitud()).isEqualByComparingTo("-5.194");
        assertThat(v.getPartidaLongitud()).isEqualByComparingTo("-80.633");
        assertThat(v.getLlegadaLatitud()).isEqualByComparingTo("-5.179");
        assertThat(v.getLlegadaLongitud()).isEqualByComparingTo("-80.654");
        assertThat(v.getParaderoSubida()).isNull();
    }

    @Test
    void laPartidaEsOpcionalPeroVaCompleta() {
        Viaje v = service.registrar(7L, viaje(null, null, null, null, null, 25));
        assertThat(v.getPartidaNombre()).isNull();
        assertThat(v.getPartidaLatitud()).isNull();

        assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, "Casa", "-5.19", null, 25)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("La partida necesita latitud y longitud");
        assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, "Madrid", "40.4", "-3.7", 25)))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void elNombreDeUnLugarSeRecortaA80Caracteres() {
        Viaje v = service.registrar(7L, viaje(null, null, "x".repeat(100), "-5.19", "-80.63", 25));

        assertThat(v.getPartidaNombre()).hasSize(80);
    }

    @Test
    void laDuracionVaDe1A240Minutos() {
        for (Integer minutos : new Integer[] {0, 241, -5}) {
            assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, null, null, null, minutos)))
                    .isInstanceOf(IllegalArgumentException.class)
                    .hasMessage("La duración del viaje debe estar entre 1 y 240 minutos");
        }
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void losParaderosTienenQueSerDeLaLinea() {
        Paradero deOtraLinea = paradero(201L, new Ruta());
        when(paraderoRepository.findById(201L)).thenReturn(Optional.of(deOtraLinea));

        assertThatThrownBy(() -> service.registrar(7L, viaje(201L, 102L, null, null, null, 25)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("El paradero 201 no es de la línea 10");
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void unaLineaQueNoExisteResponde404() {
        when(rutaRepository.findById(99L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.registrar(7L, new ViajeRequestDTO(99L, null, null,
                null, null, null, null, null, null, 25)))
                .isInstanceOf(RecursoNoEncontradoException.class);
    }

    @Test
    void elAnonimoNoTieneHistorial() {
        UsuarioAnonimo anonimo = new UsuarioAnonimo();
        anonimo.setIdUsuario(8L);
        when(usuarioRepository.findById(8L)).thenReturn(Optional.of(anonimo));

        assertThatThrownBy(() -> service.registrar(8L, viaje(null, null, null, null, null, 25)))
                .isInstanceOf(SoloRegistradosException.class);
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void noRegistraMasDe30ViajesPorDia() {
        when(viajeRepository.countByUsuarioIdUsuarioAndInicioGreaterThanEqual(7L, AHORA.toLocalDate().atStartOfDay()))
                .thenReturn(30L);

        assertThatThrownBy(() -> service.registrar(7L, viaje(null, null, null, null, null, 25)))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Ya registraste 30 viajes hoy");
        verify(viajeRepository, never()).save(any());
    }

    @Test
    void borrarMiHistorialDiceCuantosBorro() {
        when(viajeRepository.borrarDelUsuario(7L)).thenReturn(12);

        assertThat(service.borrarHistorial(7L)).isEqualTo(12);
    }
}
