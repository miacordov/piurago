package com.piuragopiura.piuragopiura_backend.service.impl;

import com.piuragopiura.piuragopiura_backend.exception.LimiteFrecuenciaException;
import com.piuragopiura.piuragopiura_backend.exception.ReporteImplausibleException;
import com.piuragopiura.piuragopiura_backend.model.Paradero;
import com.piuragopiura.piuragopiura_backend.model.ReporteGps;
import com.piuragopiura.piuragopiura_backend.model.Ruta;
import com.piuragopiura.piuragopiura_backend.model.Usuario;
import com.piuragopiura.piuragopiura_backend.model.UsuarioAnonimo;
import com.piuragopiura.piuragopiura_backend.repository.ParaderoRepository;
import com.piuragopiura.piuragopiura_backend.repository.ReporteGpsRepository;
import com.piuragopiura.piuragopiura_backend.repository.RutaRepository;
import com.piuragopiura.piuragopiura_backend.repository.UsuarioRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.data.domain.Pageable;

import java.math.BigDecimal;
import java.time.Clock;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneId;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class ReporteGpsServiceImplTest {

    @Mock private ReporteGpsRepository reporteGpsRepository;
    @Mock private UsuarioRepository usuarioRepository;
    @Mock private RutaRepository rutaRepository;
    @Mock private ParaderoRepository paraderoRepository;

    private static final ZoneId ZONA = ZoneId.systemDefault();
    private static final Clock RELOJ = Clock.fixed(Instant.parse("2026-01-01T12:00:00Z"), ZONA);
    private static final LocalDateTime AHORA = LocalDateTime.now(RELOJ);

    private ReporteGpsServiceImpl service;

    @BeforeEach
    void setUp() {
        // intervalo 3 s, velocidad máxima 90 km/h, tolerancia 600 m, reloj fijo.
        service = new ReporteGpsServiceImpl(reporteGpsRepository, usuarioRepository, rutaRepository,
                paraderoRepository, 3, 90.0, 600.0, RELOJ);
    }

    private void usuarioYRutaExisten() {
        Usuario usuario = new UsuarioAnonimo();
        usuario.setIdUsuario(1L);
        Ruta ruta = new Ruta();
        ruta.setIdRuta(2L);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(usuario));
        when(rutaRepository.findById(2L)).thenReturn(Optional.of(ruta));
    }

    private ReporteGps reporteEn(LocalDateTime cuando, String lat, String lng) {
        ReporteGps r = new ReporteGps();
        r.setLatitud(new BigDecimal(lat));
        r.setLongitud(new BigDecimal(lng));
        r.setFechaHora(cuando);
        return r;
    }

    private Paradero paradero(String lat, String lng, int orden) {
        Paradero p = new Paradero();
        p.setLatitud(new BigDecimal(lat));
        p.setLongitud(new BigDecimal(lng));
        p.setOrdenSecuencial((short) orden);
        return p;
    }

    @Test
    void rechazaUnaLatitudFueraDePeruSinTocarLaBaseDeDatos() {
        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("10.0"), new BigDecimal("-80.0")))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Latitud fuera de rango");

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void rechazaUnaLongitudFueraDePeruSinTocarLaBaseDeDatos() {
        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-5.0"), new BigDecimal("-10.0")))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Longitud fuera de rango");

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void rechazaUnUsuarioInexistente() {
        when(usuarioRepository.findById(1L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-5.19"), new BigDecimal("-80.63")))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Usuario no encontrado");

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void rechazaUnaRutaInexistente() {
        Usuario usuario = new UsuarioAnonimo();
        usuario.setIdUsuario(1L);
        when(usuarioRepository.findById(1L)).thenReturn(Optional.of(usuario));
        when(rutaRepository.findById(2L)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-5.19"), new BigDecimal("-80.63")))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("Ruta no encontrada");

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void registraElReporteConUsuarioRutaYCoordenadas() {
        usuarioYRutaExisten();
        when(reporteGpsRepository.save(any(ReporteGps.class))).thenAnswer(inv -> inv.getArgument(0));

        ReporteGps guardado = service.registrarReporte(1L, 2L, new BigDecimal("-5.19"), new BigDecimal("-80.63"));

        assertThat(guardado.getLatitud()).isEqualByComparingTo("-5.19");
        assertThat(guardado.getLongitud()).isEqualByComparingTo("-80.63");
    }

    @Test
    void rechazaUnSegundoReporteDemasiadoProntoCon429() {
        usuarioYRutaExisten();
        // El usuario reportó hace 1 s; el intervalo mínimo es 3 s.
        when(reporteGpsRepository.findFirstByUsuario_IdUsuarioOrderByFechaHoraDesc(1L))
                .thenReturn(Optional.of(reporteEn(AHORA.minusSeconds(1), "-5.19", "-80.63")));

        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-5.19"), new BigDecimal("-80.63")))
                .isInstanceOf(LimiteFrecuenciaException.class);

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void elRetryAfterReflejaLosSegundosQueFaltan() {
        usuarioYRutaExisten();
        when(reporteGpsRepository.findFirstByUsuario_IdUsuarioOrderByFechaHoraDesc(1L))
                .thenReturn(Optional.of(reporteEn(AHORA.minusSeconds(1), "-5.19", "-80.63")));

        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-5.19"), new BigDecimal("-80.63")))
                .isInstanceOfSatisfying(LimiteFrecuenciaException.class,
                        ex -> assertThat(ex.getRetryAfterSegundos()).isBetween(1, 3));
    }

    @Test
    void rechazaUnSaltoDeVelocidadImposibleCon422() {
        usuarioYRutaExisten();
        // Hace 5 s el usuario estaba a ~90 km de aquí: velocidad imposible.
        when(reporteGpsRepository.findFirstByUsuario_IdUsuarioOrderByFechaHoraDesc(1L))
                .thenReturn(Optional.of(reporteEn(AHORA.minusSeconds(5), "-5.19", "-80.63")));

        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-6.0"), new BigDecimal("-80.0")))
                .isInstanceOf(ReporteImplausibleException.class)
                .hasMessageContaining("velocidad");

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void rechazaUnPuntoFueraDelRecorridoCon422() {
        usuarioYRutaExisten();
        // La línea va por una recta corta; el punto cae a varios km.
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(2L))
                .thenReturn(List.of(paradero("-5.190", "-80.630", 1),
                                    paradero("-5.200", "-80.630", 2)));

        assertThatThrownBy(() -> service.registrarReporte(1L, 2L, new BigDecimal("-5.300"), new BigDecimal("-80.700")))
                .isInstanceOf(ReporteImplausibleException.class)
                .hasMessageContaining("recorrido");

        verify(reporteGpsRepository, never()).save(any());
    }

    @Test
    void aceptaUnPuntoCercaDelRecorrido() {
        usuarioYRutaExisten();
        when(paraderoRepository.findByRuta_IdRutaOrderByOrdenSecuencialAsc(2L))
                .thenReturn(List.of(paradero("-5.190", "-80.630", 1),
                                    paradero("-5.200", "-80.630", 2)));
        when(reporteGpsRepository.save(any(ReporteGps.class))).thenAnswer(inv -> inv.getArgument(0));

        // A unos 50 m de la recta: dentro de la tolerancia de 600 m.
        ReporteGps guardado = service.registrarReporte(1L, 2L, new BigDecimal("-5.195"), new BigDecimal("-80.6305"));

        assertThat(guardado.getLatitud()).isEqualByComparingTo("-5.195");
    }

    @Test
    void obtenerUltimosPideUnaPaginaDelTamanoIndicado() {
        when(reporteGpsRepository.findByRuta_IdRutaOrderByFechaHoraDesc(eq(2L), any(Pageable.class)))
                .thenReturn(List.of());

        service.obtenerUltimos(2L, 5);

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(reporteGpsRepository).findByRuta_IdRutaOrderByFechaHoraDesc(eq(2L), captor.capture());
        assertThat(captor.getValue().getPageSize()).isEqualTo(5);
        assertThat(captor.getValue().getPageNumber()).isZero();
    }

    @Test
    void obtenerRecientesPideLosReportesDesdeLaHoraIndicada() {
        LocalDateTime desde = AHORA.minusMinutes(5);
        when(reporteGpsRepository.findByRuta_IdRutaAndFechaHoraAfterOrderByFechaHoraDesc(
                eq(2L), eq(desde), any(Pageable.class))).thenReturn(List.of());

        service.obtenerRecientes(2L, desde);

        ArgumentCaptor<Pageable> captor = ArgumentCaptor.forClass(Pageable.class);
        verify(reporteGpsRepository).findByRuta_IdRutaAndFechaHoraAfterOrderByFechaHoraDesc(
                eq(2L), eq(desde), captor.capture());
        assertThat(captor.getValue().getPageNumber()).isZero();
        assertThat(captor.getValue().getPageSize()).isEqualTo(ReporteGpsServiceImpl.MAX_REPORTES_RECIENTES);
    }
}
